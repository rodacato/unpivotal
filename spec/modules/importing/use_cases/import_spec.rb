require "domain_helper"

RSpec.describe Importing::UseCases do
  include Dry::Monads[:result]

  let(:files) { MemoryFiles.new(good: "known", bad: "other") }
  let(:tracker) { MemoryTracker.new }
  let(:items) { [ item("Uno", "idea"), item("Dos", "started", type: "bug"), item("Tres", "ready"), item("Cuatro", "done") ] }
  let(:outside) { { files:, tracker:, source: KnownBoard.new(*items) } }
  let(:project) { { name: "Cafetería Nube", space: "Freelance", starting_velocity: 5 } }

  def item(title, stage, type: "feature") = Importing::Domain::Item.new(title:, stage:, type:)
  def refused(reason) = eq(Failure(Importing::Domain::Refusal.new(reason:)))

  describe described_class::Receive do
    it "keeps a file that can be understood" do
      id = described_class.new(**outside).call("known").value!

      expect(files.find(id)).to eq("known")
    end

    it "keeps nothing else" do
      expect(files).not_to receive(:keep)
      expect(described_class.new(**outside).call("other")).to refused(:not_json)
    end
  end

  describe described_class::Preview do
    it "says what would enter, and changes nothing" do
      plan = described_class.new(**outside).call("good").value!.plan

      expect(plan).to have_attributes(size: 3, waiting_for_points: 1, done: 1)
      expect(tracker.projects).to be_empty
    end

    it "says when the file is gone" do
      expect(described_class.new(**outside).call("missing")).to refused(:file_is_gone)
    end
  end

  describe described_class::Import do
    it "creates the project with its lists in order, and forgets the file" do
      expect(described_class.new(**outside).call("good", project:)).to eq(Success(1))

      expect(tracker.projects).to eq([ project ])
      expect(tracker.lists).to eq("current" => %w[Dos], "backlog" => [], "icebox" => %w[Tres Uno])
      expect(tracker.steps["Dos"]).to eq(%w[start])
      expect(files.find("good")).to be_nil
    end

    it "keeps the file when a story is refused, so the owner can try again" do
      import = described_class.new(**outside, tracker: MemoryTracker.new(refuses: "Uno"))

      expect(import.call("good", project:)).to refused(:story_refused)
      expect(files.find("good")).to eq("known")
    end
  end
end
