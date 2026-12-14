# Login with GitHub, for the installations that give both values of an OAuth app. docs/adr/0004 says why.
id, secret = %w[LOGIN_GITHUB_ID LOGIN_GITHUB_SECRET].map { |name| ENV[name].presence }

# With only one of them, the login would go back to the password without a word.
raise "LOGIN_GITHUB_ID and LOGIN_GITHUB_SECRET go together: set both, or neither" if id.nil? != secret.nil?

Rails.application.config.x.git_hub_login = id.present?

OmniAuth.config.logger = Rails.logger
# Its default in development is to raise when somebody presses Cancel.
OmniAuth.config.failure_raise_out_environments = []

# It asks GitHub for no permission: who the person is comes without one.
Rails.application.config.middleware.use(OmniAuth::Builder) { provider :github, id, secret, pkce: true } if id
