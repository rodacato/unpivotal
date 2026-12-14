require_relative "boot"

# A field of a form is read into memory, and a file goes to disk. Rack would let the fields of one form take 16 MB.
ENV["RACK_MULTIPART_BUFFERED_UPLOAD_BYTESIZE_LIMIT"] ||= (1024 * 1024).to_s

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
# require "active_job/railtie"
require "active_record/railtie"
# require "active_storage/engine"
require "action_controller/railtie"
# require "action_mailer/railtie"
# require "action_mailbox/engine"
# require "action_text/engine"
require "action_view/railtie"
# require "action_cable/engine"
# require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Unpivotal
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    config.time_zone = ENV.fetch("OWNER_TIME_ZONE", "America/Mexico_City")
    config.i18n.default_locale = :es
    config.i18n.available_locales = [ :es, :en ]

    # The history is protected by triggers, which schema.rb cannot hold.
    config.active_record.schema_format = :sql

    # Turbo adds public routes for native apps, which this app does not have.
    config.turbo.draw_routes = false
  end
end
