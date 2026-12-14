require "rails_helper"

RSpec.describe Stories::Adapters::Database do
  it_behaves_like "a story store" do
    let(:project) { create_project }
    let(:store) { described_class.new }
    let(:project_id) { project.id }
    let!(:id) { take(add_story(project), "start", "finish", "deliver").id }
  end

  it "brings an archived story back to its place, also when the others moved meanwhile" do
    project = create_project
    a, _b, c, d = %w[A B C D].map { |title| add_story(project, title, panel: "icebox") }
    archived = run(:Archive, a.id).value!
    run(:Move, d.id, to: "icebox", place: c.id)
    run(:Undo, archived.id)

    expect(titles(project, "icebox")).to eq(%w[C D B A])
  end
end
