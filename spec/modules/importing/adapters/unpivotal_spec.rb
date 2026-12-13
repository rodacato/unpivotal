require "rails_helper"

RSpec.describe Importing::Adapters::Unpivotal do
  let(:tracker) { described_class.new }
  let(:project_id) { tracker.add_project(name: "Cafetería Nube", space: "freelance", starting_velocity: 5).value! }

  def item(title, **fields) = Importing::Domain::Item.new(title:, **fields)

  it "creates the project in the space of that name, or in a new one" do
    space = Space.create!(name: "Freelance")

    expect(Project.find(project_id)).to have_attributes(name: "Cafetería Nube", space:, starting_velocity: 5)
    other = tracker.add_project(name: "Huerto", space: "Personal", starting_velocity: 3).value!
    expect(Project.find(other).space.name).to eq("Personal")
  end

  it "says what is wrong with the project" do
    project_id
    [ { name: "Cafetería Nube", space: "Freelance", starting_velocity: 5 }, { name: "Otro", space: " ", starting_velocity: 5 },
      { name: "Otro", space: "Freelance", starting_velocity: 0 } ].each do |project|
      expect(tracker.add_project(**project).failure).to have_attributes(reason: :project_is_wrong, details: { problems: [ be_present ] })
    end
  end

  it "adds a story with its steps, told by the import" do
    event = tracker.add_story(project_id, item("Se cae al pagar", type: "bug", description: "Texto"), panel: "backlog", steps: %w[start finish]).value!

    expect(event.story).to have_attributes(title: "Se cae al pagar", description: "Texto", state: "finished")
    expect(event.story.events.map { |told| [ told.kind, told.actor ] }).to eq([ %w[created import], %w[started import], %w[finished import] ])
  end

  it "says which story was refused, and why" do
    expect(tracker.add_story(project_id, item("Sin puntos"), panel: "backlog").failure)
      .to have_attributes(reason: :story_is_wrong, details: { title: "Sin puntos", why: :needs_estimate })
  end

  it "leaves nothing behind when the import stops halfway" do
    board = github_board(github_item("Uno"), github_item("Dos"))
    files = MemoryFiles.new(one: board)
    allow(tracker).to receive(:add_story).and_wrap_original do |original, id, item, **rest|
      item.title == "Uno" ? Dry::Monads::Failure(:planted) : original.call(id, item, **rest)
    end
    result = Importing::UseCases::Import.new(files:, tracker:).call("one", project: { name: "Huerto", space: "Personal", starting_velocity: 5 })

    expect(result).to eq(Dry::Monads::Failure(:planted))
    expect([ Space, Project, Story, Event ].map(&:count)).to all(eq(0))
  end
end
