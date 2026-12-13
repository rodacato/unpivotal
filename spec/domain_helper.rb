# Loads the domain alone, so a spec that needs Rails fails here.
require_relative "spec_helper"
require "date"
require "zeitwerk"

unless defined?(Rails)
  loader = Zeitwerk::Loader.new
  loader.push_dir(File.expand_path("../app/domain", __dir__))
  loader.setup
end
