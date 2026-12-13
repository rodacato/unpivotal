require "rails_helper"

RSpec.describe Stories::Adapters::Database do
  it_behaves_like "a story store" do
    let(:project) { create_project }
    let(:store) { described_class.new }
    let(:project_id) { project.id }
    let!(:id) { take(add_story(project), "start", "finish", "deliver").id }
  end
end
