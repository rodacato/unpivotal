# The app holds private notes, so a parameter is hidden from the logs unless it is listed here. The number of a
# story is not: the address already says it, and anybody can send one of any length.
SAFE_TO_LOG = %w[controller action format _method].freeze

Rails.application.config.filter_parameters += [ /\A(?!(?:#{SAFE_TO_LOG.join("|")})\z)/ ]
