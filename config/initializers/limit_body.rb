# Refuses a body that is larger than anything the app asks for, before Rails reads it into parameters. That happens before a
# controller can say who is asking. Puma has its own limit, in config/puma.rb, for what it keeps on disk until it is whole.
class LimitBody
  # A long description travels twice when it is saved: as it is now and as it was.
  MOST = 1.megabyte
  # A board to import is up to 10 MB, and the form around it needs a little more.
  MOST_IN_AN_IMPORT = 11.megabytes

  def initialize(app)
    @app = app
  end

  def call(env)
    return @app.call(env) if env["CONTENT_LENGTH"].to_i <= most_for(env)

    [ 413, { "content-type" => "application/json" }, [ { message: I18n.t("too_large") }.to_json ] ]
  end

  private

  # Without a boundary it is not a file, and Rack would read it all as the fields of a form.
  def most_for(env)
    env["PATH_INFO"] == "/importar" && env["CONTENT_TYPE"].to_s.match?(%r{\Amultipart/form-data;.*boundary=}i) ? MOST_IN_AN_IMPORT : MOST
  end
end

Rails.application.config.middleware.insert_before 0, LimitBody
