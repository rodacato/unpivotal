require "domain_helper"

RSpec.describe Journal::Domain::Cycle do
  HOUR = 3600

  # Hours after Monday 7 December 2026 at nine, on the owner's clock.
  def step(kind, hours, story_id: 1, unstarted: false)
    at = Time.utc(2026, 12, 7, 9) + hours * HOUR
    described_class::Step.new(story_id:, kind:, at:, on: at.to_date, unstarted:)
  end

  def hours_by_stage(steps)
    described_class.stages(steps).map { |stage| [ stage.name, stage.seconds / HOUR ] }
  end

  it "measures Started to Delivered, and Delivered to the accept" do
    steps = [ step("started", 0), step("finished", 20), step("delivered", 26), step("accepted", 50) ]
    expect(hours_by_stage(steps)).to eq([ [ :started, 26 ], [ :review, 24 ] ])
  end

  it "measures how long a rejected story takes to be delivered again, and reviews each delivery" do
    steps = [ step("started", 0), step("delivered", 10), step("rejected", 12), step("finished", 30), step("delivered", 40), step("accepted", 41) ]
    expect(hours_by_stage(steps)).to eq([ [ :started, 10 ], [ :review, 2 ], [ :comeback, 28 ], [ :review, 1 ] ])
  end

  it "dates each stage on the day that it ended" do
    stages = described_class.stages([ step("started", 0), step("delivered", 50) ])
    expect(stages.map(&:ended_on)).to eq([ Date.new(2026, 12, 9) ])
  end

  it "forgets a delivery that was undone, and waits for the next one" do
    steps = [ step("started", 0), step("delivered", 5), step("undone", 6), step("delivered", 30), step("accepted", 32) ]
    expect(hours_by_stage(steps)).to eq([ [ :started, 30 ], [ :review, 2 ] ])
  end

  it "forgets a reject that was undone, so the story was never sent back" do
    steps = [ step("started", 0), step("delivered", 5), step("rejected", 6), step("undone", 7), step("accepted", 9) ]
    expect(hours_by_stage(steps)).to eq([ [ :started, 5 ], [ :review, 4 ] ])
    expect(described_class.rejections(steps)).to eq(1 => 0)
  end

  it "leaves out the time that the story was archived" do
    steps = [ step("started", 0), step("delivered", 4), step("archived", 5), step("restored", 105), step("accepted", 106) ]
    expect(hours_by_stage(steps)).to eq([ [ :started, 4 ], [ :review, 2 ] ])
  end

  it "gives no duration to a stage that has not ended, also when the story stays archived" do
    expect(hours_by_stage([ step("started", 0), step("archived", 3) ])).to be_empty
    expect(hours_by_stage([ step("started", 0), step("delivered", 4) ])).to eq([ [ :started, 4 ] ])
  end

  it "starts again from zero when the story went back to unstarted" do
    steps = [ step("started", 0), step("moved", 10, unstarted: true), step("started", 100), step("delivered", 103) ]
    expect(hours_by_stage(steps)).to eq([ [ :started, 3 ] ])
  end

  it "reads each story apart, and counts its rejects" do
    steps = [ step("started", 0), step("started", 1, story_id: 2), step("delivered", 2), step("rejected", 3),
              step("delivered", 9, story_id: 2), step("delivered", 13) ]

    expect(described_class.stages(steps).map { |stage| [ stage.story_id, stage.name ] })
      .to contain_exactly([ 1, :started ], [ 1, :review ], [ 1, :comeback ], [ 2, :started ])
    expect(described_class.rejections(steps)).to eq(1 => 1, 2 => 0)
  end

  it "takes the middle value, or the mean of the two in the middle" do
    expect(described_class.median([ 9, 1, 5 ])).to eq(5)
    expect(described_class.median([ 4, 1, 3, 2 ])).to eq(2.5)
    expect(described_class.median([])).to be_nil
  end
end
