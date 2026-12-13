require "rails_helper"

RSpec.describe Stories::Adapters::Database do
  it_behaves_like "a story store" do
    let(:store) { described_class.new }
    let(:id) { take(add_story(create_project), "start", "finish", "deliver").id }
  end
end
