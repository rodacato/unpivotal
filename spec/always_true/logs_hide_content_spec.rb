require "rails_helper"

RSpec.describe "Content is filtered from the logs" do
  let(:filter) { ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters) }

  it "hides every parameter that is not listed as safe" do
    logged = filter.filter("password" => "x", "title" => "Una idea", "story" => { "note" => "privada" }, "id" => "142")

    expect(logged).to eq("password" => "[FILTERED]", "title" => "[FILTERED]", "story" => "[FILTERED]", "id" => "142")
  end
end
