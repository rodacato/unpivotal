require "rails_helper"

RSpec.describe Stories::Adapters::Database do
  it_behaves_like "a story store" do
    let(:project) { create_project }
    let(:store) { described_class.new }
    let(:project_id) { project.id }
    let!(:id) { take(add_story(project), "start", "finish", "deliver").id }
  end

  it "refuses to block by a story that is gone, or of another space, before asking the rule" do
    cafe = create_project
    story = add_story(cafe)
    gone = add_story(cafe, "Se purga").tap { |purged| Stories::Adapters::Purge.new(purged).call }
    far = add_story(create_project(name: "Huerto", space: "Personal"), "Regar")
    by = { actor: Actor::OWNER, now: BoardHelper::THURSDAY }

    [ gone.id, far.id ].each do |blocking_id|
      expect(described_class.new.block_by_story(story.id, blocking_id:, **by) { raise "asked the rule" })
        .to eq(Stories::Domain::Refusal.new(:unknown_story))
    end
  end

  describe "the number of a story" do
    let(:cafe) { create_project }
    let(:huerto) { create_project(name: "Huerto", space: "Personal") }

    it "starts at 1 in each project and counts on from there" do
      first, second = add_story(cafe, "Uno"), add_story(cafe, "Dos")

      expect([ first.number, second.number, add_story(huerto, "Otra").number ]).to eq([ 1, 2, 1 ])
    end

    it "is never given again after its story is archived" do
      run(:Archive, add_story(cafe, "Uno").id)

      expect(add_story(cafe, "Dos").number).to eq(2)
    end

    it "is never given again after its story is purged" do
      Stories::Adapters::Purge.new(add_story(cafe, "Uno")).call

      expect(add_story(cafe, "Dos").number).to eq(2)
    end

    it "cannot be shared by two stories of one project" do
      taken = add_story(cafe, "Uno")

      expect { add_story(cafe, "Dos").update_columns(number: taken.number) }.to raise_error(ActiveRecord::RecordNotUnique)
    end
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
