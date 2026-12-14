ENV["RAILS_ENV"] ||= "test"
# Invented. They put the login with GitHub in place, and each example says if it is on.
ENV.update("LOGIN_GITHUB_ID" => "invented-id", "LOGIN_GITHUB_SECRET" => "invented-secret")
require_relative "../config/environment"
abort("The Rails environment is running in production mode!") if Rails.env.production?

require "rspec/rails"
Rails.root.glob("spec/support/*.rb").sort_by(&:to_s).each { |file| require file }
ActiveRecord::Migration.maintain_test_schema!

RSpec.configure do |config|
  config.use_transactional_fixtures = true
  config.filter_rails_from_backtrace!
  config.include ActiveSupport::Testing::TimeHelpers
  config.include LoginHelper, type: :request
  config.include BoardHelper
  config.include GitHubExport
  config.include PageHelper, type: :request
  config.include McpHelper, type: :request
  config.before { Rails.cache.clear }
  config.before { |example| Rails.configuration.x.git_hub_login = example.metadata.fetch(:git_hub_login, false) }
end
