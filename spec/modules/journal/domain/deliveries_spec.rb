require "domain_helper"

RSpec.describe Journal::Domain::Deliveries do
  let(:monday) { Date.new(2026, 12, 7) }
  let(:claude) { Actor.agent("claude", name: "Claude", model: "modelo-a") }
  let(:codex) { Actor.agent("codex", name: "Codex", model: "modelo-b") }

  def step(kind, day, actor: Actor::OWNER, story_id: 1, **facts)
    on = monday + day
    Journal::Domain::Cycle::Step.new(story_id:, kind:, at: Time.utc(on.year, on.month, on.day, 10), on:, actor:, **facts)
  end

  def counts(steps, since: monday)
    described_class.by_agent(steps, since:).map { |tally| [ tally.handle, tally.model, tally.delivered, tally.rejected, tally.first_time ] }
  end

  it "gives a delivery to whoever finished the work, though the owner delivered it" do
    steps = [ step("started", 0, actor: claude), step("finished", 0, actor: claude), step("delivered", 1), step("accepted", 2) ]
    expect(counts(steps)).to eq([ [ "claude", "modelo-a", 1, 0, 1 ] ])
  end

  it "counts a reject against the delivery it came from, and nothing passed at the first try" do
    steps = [ step("finished", 0, actor: claude), step("delivered", 0), step("rejected", 1),
              step("finished", 2, actor: codex), step("delivered", 2), step("accepted", 3) ]

    expect(counts(steps)).to eq([ [ "claude", "modelo-a", 1, 1, 0 ], [ "codex", "modelo-b", 1, 0, 0 ] ])
  end

  it "gives a chore to the agent whose Finish delivered it, and not to who finished it before" do
    steps = [ step("finished", 0, actor: codex), step("delivered", 0), step("rejected", 1),
              step("delivered", 2, actor: claude, finishes: true), step("accepted", 3) ]

    expect(counts(steps)).to eq([ [ "claude", "modelo-a", 1, 0, 0 ], [ "codex", "modelo-b", 1, 1, 0 ] ])
  end

  it "gives nobody the accept of a chore that went back to unstarted and the owner finished" do
    steps = [ step("delivered", 0, actor: claude, finishes: true), step("moved", 1, unstarted: true), step("started", 1), step("accepted", 2) ]
    expect(counts(steps)).to eq([ [ "claude", "modelo-a", 1, 0, 0 ] ])
  end

  it "does not count an accept that was undone" do
    steps = [ step("finished", 0, actor: claude), step("delivered", 0), step("accepted", 1), step("undone", 1) ]
    expect(counts(steps)).to eq([ [ "claude", "modelo-a", 1, 0, 0 ] ])
  end

  it "tells the same agent apart by the model that it declared" do
    first = [ step("finished", 0, actor: claude), step("delivered", 0) ]
    second = [ step("finished", 0, actor: claude.with(model: "modelo-c"), story_id: 2), step("delivered", 0, story_id: 2) ]

    expect(counts(first + second).map { |row| row[1] }).to eq(%w[modelo-a modelo-c])
  end

  it "leaves out the work of the owner, and deliveries before the period" do
    owner = [ step("finished", 0), step("delivered", 0) ]
    earlier = [ step("finished", -7, actor: claude, story_id: 2), step("delivered", -7, story_id: 2), step("rejected", 1, story_id: 2) ]

    expect(counts(owner + earlier)).to be_empty
  end
end
