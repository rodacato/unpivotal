# Loads the domain, the ports and the use cases alone, so a spec that needs Rails fails here.
require_relative "spec_helper"
require "date"
require "zeitwerk"
require "dry/monads"

unless defined?(Rails)
  loader = Zeitwerk::Loader.new
  %w[domain modules].each { |name| loader.push_dir(File.expand_path("../app/#{name}", __dir__)) }
  loader.ignore(File.expand_path("../app/modules/*/{adapters,queries}", __dir__))
  loader.setup
  %w[fixed_clock memory_store a_story_store importing_in_memory test_images].each { |name| require_relative "support/#{name}" }
end
