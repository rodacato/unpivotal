require "domain_helper"

RSpec.describe Journal::Domain::Summary do
  let(:wednesday) { Date.new(2026, 12, 9) }
  let(:day) { Journal::Domain::Period.day(wednesday) }
  let(:week) { day.week }

  def fact(id, kind, on: wednesday, story_id: 24, actor: Actor::OWNER) = Journal::Domain::Fact.new(id:, story_id:, kind:, on:, actor:)
  def standing(*facts) = Journal::Domain::Progress.standing(facts)
  def summary(period, facts: [], accepted_on: {}) = described_class.of(period, accepted_on:, facts:)

  it "tells the steps of each story once, in order" do
    facts = [ fact(1, "started"), fact(2, "note_added"), fact(3, "note_added"), fact(4, "finished", story_id: 25) ]

    expect(summary(day, facts:).progressed).to eq(24 => %w[started note_added], 25 => %w[finished])
  end

  it "tells an accepted story as accepted only, and as progress on the days before" do
    facts = [ fact(1, "delivered", on: wednesday - 1), fact(2, "accepted") ]
    accepted_on = { 24 => wednesday }

    expect(summary(day, facts:, accepted_on:)).to have_attributes(accepted: [ 24 ], progressed: {})
    expect(summary(week, facts:, accepted_on:)).to have_attributes(accepted: [ 24 ], progressed: {})
    expect(summary(Journal::Domain::Period.day(wednesday - 1), facts:, accepted_on:)).to have_attributes(accepted: [], progressed: { 24 => %w[delivered] })
  end

  it "goes from Monday to Sunday in a week" do
    inside, outside = [ wednesday - 2, wednesday + 4 ], [ wednesday - 3, wednesday + 5 ]
    facts = (inside + outside).map.with_index { |on, index| fact(index, "started", story_id: index, on:) }

    expect(summary(week, facts:).progressed.keys).to eq([ 0, 1 ])
  end

  it "says which agents worked on a story, also when it ended accepted, and names each one once" do
    claude = Actor.agent("claude", name: "Claude", model: "uno")
    codex = Actor.agent("codex", name: "Codex", role: "review")
    facts = [ fact(1, "started", actor: claude), fact(2, "note_added", actor: codex), fact(3, "finished", actor: claude.with(model: "dos", order: "ciérrala")),
              fact(4, "started", story_id: 25), fact(5, "started", story_id: 26, actor: claude, on: wednesday - 1) ]

    expect(summary(day, facts:, accepted_on: { 24 => wednesday }).agents).to eq(24 => [ claude.with(model: nil), codex ])
  end

  it "is empty without changes" do
    expect(summary(day)).to be_empty
    expect(summary(day, accepted_on: { 1 => wednesday })).not_to be_empty
  end

  describe "what is blocked" do
    def blocked(from:, until_day: nil) = Journal::Domain::Blocked.new(story_id: 26, from:, until: until_day)
    def on(date, *blockers, facts: []) = described_class.of(Journal::Domain::Period.day(date), accepted_on: {}, facts:, blockers:)

    it "is told from the day it began to the one before it ended" do
      tuesday = wednesday - 1
      blocker = blocked(from: tuesday, until_day: wednesday + 1)

      expect((-2..1).to_h { |days| [ days, on(wednesday + days, blocker).blocked ] }).to eq(-2 => {}, -1 => { 26 => tuesday }, 0 => { 26 => tuesday }, 1 => {})
      expect(on(tuesday, blocker).newly_blocked).to eq([ 26 ])
      expect(on(wednesday, blocker)).to be_empty
    end

    it "is told once when blocking it was all that happened" do
      blocker = blocked(from: wednesday)
      steps = [ fact(1, "blocked", story_id: 26), fact(2, "note_added", story_id: 26) ]

      expect(on(wednesday, blocker, facts: steps.first(1)).progressed).to be_empty
      expect(on(wednesday, blocker, facts: steps).progressed).to eq(26 => %w[blocked note_added])
    end
  end

  describe "progress" do
    it "counts what an agent did" do
      expect(standing(fact(1, "started", actor: Actor.agent("claude"))).map(&:id)).to eq([ 1 ])
    end

    it "leaves out what was undone, also when an image was added or removed between" do
      expect(standing(fact(1, "started"), fact(2, "image_added"), fact(3, "image_removed"), fact(4, "undone")).map(&:id)).to eq([])
    end

    it "leaves out what was undone, also when a note came between" do
      expect(standing(fact(1, "started"), fact(2, "finished"), fact(3, "note_added"), fact(4, "undone")).map(&:id)).to eq([ 1, 3 ])
    end

    it "undoes only within the same story, and only the last change" do
      expect(standing(fact(1, "started", story_id: 7), fact(2, "started"), fact(3, "estimated"), fact(4, "undone")).map(&:id)).to eq([ 1, 2 ])
    end

    it "counts a finished task, and nothing else that happens to tasks" do
      tasks = %w[tasks_added task_done task_reopened task_corrected task_removed].map.with_index(1) { |kind, id| fact(id, kind).with(task_id: id) }

      expect(standing(*tasks).map(&:kind)).to eq(%w[task_done])
    end

    it "leaves out a task ticked by mistake and unticked the same day" do
      facts = [ fact(1, "task_done").with(task_id: 3), fact(2, "task_done").with(task_id: 4), fact(3, "task_reopened").with(task_id: 3) ]

      expect(standing(*facts).map(&:id)).to eq([ 2 ])
      expect(summary(day, facts: standing(fact(1, "task_done").with(task_id: 3), fact(2, "task_reopened").with(task_id: 3))).progressed).to be_empty
    end

    it "counts a task done again after it was reopened" do
      facts = [ fact(1, "task_done").with(task_id: 3), fact(2, "task_reopened").with(task_id: 3), fact(3, "task_done").with(task_id: 3) ]

      expect(standing(*facts).map(&:id)).to eq([ 3 ])
    end

    it "leaves out what was undone, also when a task came between, and never a task" do
      expect(standing(fact(1, "started"), fact(2, "finished"), fact(3, "task_done"), fact(4, "undone")).map(&:id)).to eq([ 1, 3 ])
    end

    it "leaves out what another did, and what is not progress" do
      expect(standing(fact(1, "started", actor: Actor::IMPORT), fact(2, "moved"), fact(3, "created"), fact(4, "edited"))).to be_empty
    end
  end
end
