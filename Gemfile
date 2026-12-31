source "https://rubygems.org"

gem "rails", "~> 8.1.4", ">= 8.1.4.1"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem "importmap-rails"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
gem "bcrypt", "~> 3.1.7"

# Renders descriptions and notes written in markdown; Rails has no renderer [https://github.com/gjtorikian/commonmarker]
gem "commonmarker", "~> 3.0"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

group :development, :test do
  gem "rspec-rails", "~> 8.0"

  # Finds keys of config/locales missing from it or no longer used [https://github.com/glebm/i18n-tasks]
  gem "i18n-tasks", "~> 1.2", require: false

  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem "bundler-audit", require: false

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false
end

group :development do
  # Deploys the app. Here so that a deploy uses the version that this repository was tested with.
  gem "kamal", require: false

  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"
end

# A use case answers Success or Failure, and the caller matches on it [docs/adr/0002]
gem "dry-monads", "~> 1.11"
# Checks what comes from outside, with its problems by name
gem "dry-validation", "~> 1.11"

# Logs in with GitHub. It owns the exchange with the provider, where a mistake opens the app, and Google fits in it later
gem "omniauth-github", "~> 2.0"
# OmniAuth does not read the token that Rails puts in its forms
gem "omniauth-rails_csrf_protection", "~> 2.0"
# Below this version it can send its token to another server (CVE-2026-54603, GHSA-h4fh-g8xf-8255), and Bundler chose one
gem "oauth2", ">= 2.1.0", require: false

# Speaks the Model Context Protocol, which is how agents use the app. It changes version several times a year [docs/adr/0005]
gem "mcp", "~> 1.14"
