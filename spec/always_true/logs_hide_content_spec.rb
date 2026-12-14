require "rails_helper"

RSpec.describe "Content is filtered from the logs" do
  let(:filter) { ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters) }

  it "hides every parameter that is not listed as safe" do
    logged = filter.filter("password" => "x", "title" => "Una idea", "story" => { "note" => "privada" }, "id" => 142, "action" => "show")

    expect(logged).to eq("password" => "[FILTERED]", "title" => "[FILTERED]", "story" => "[FILTERED]", "id" => "[FILTERED]", "action" => "show")
  end

  it "keeps the text of a refused row out of the error, which is logged" do
    story = add_story(create_project, description: "texto privado")

    expect { story.update_columns(title: " ") }.to raise_error(ActiveRecord::StatementInvalid) { |error|
      expect(error.message).to include("stories_have_a_title")
      expect(error.message).not_to include("texto privado")
    }
  end
end
