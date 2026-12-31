# Refuses a body that is larger than anything the app asks for, before Rails reads it into parameters. That happens before a
# controller can say who is asking. Puma has its own limit, in config/puma.rb, for what it keeps on disk until it is whole.
class LimitBody
  # A long description travels twice when it is saved: as it is now and as it was.
  MOST = 1.megabyte
  # A board to import, or the images of a story sent together, are up to 10 MB, the settings of a project bring a logo, which is less, and the form around them needs a little more.
  MOST_IN_A_FILE = 11.megabytes
  TAKES_FILES = %r{\A/(?:imports|stories/\d+/images|projects/\d+)\z}

  def initialize(app)
    @app = app
  end

  def call(env)
    return @app.call(env) if env["CONTENT_LENGTH"].to_i <= most_for(env)

    [ 413, { "content-type" => "application/json" }, [ { message: too_large }.to_json ] ]
  end

  private

  # In the owner's language, as everything else: InterfaceLanguage runs in the controllers, after this. Being first, this
  # runs before the executor that gives the connection back, so it has to give it back itself.
  def too_large
    locale = ActiveRecord::Base.with_connection { Owner.pick(:locale) } || I18n.default_locale
    I18n.with_locale(locale) { I18n.t("too_large") }
  end

  # Without a boundary it is not a file, and Rack would read it all as the fields of a form.
  def most_for(env)
    env["PATH_INFO"].to_s.match?(TAKES_FILES) && env["CONTENT_TYPE"].to_s.match?(%r{\Amultipart/form-data;.*boundary=}i) ? MOST_IN_A_FILE : MOST
  end
end

Rails.application.config.middleware.insert_before 0, LimitBody
