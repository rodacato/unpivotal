# The app holds private notes, so a parameter is hidden from the logs unless it is listed here.
SAFE_TO_LOG = %w[controller action format id _method].freeze

Rails.application.config.filter_parameters += [ /\A(?!(?:#{SAFE_TO_LOG.join("|")})\z)/ ]
