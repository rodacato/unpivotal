require "domain_helper"

RSpec.describe Plan do
  def story(id, points, state = "unstarted", type: "feature")
    Stories::Domain::Facts.new(id:, type:, state:, estimate: (points if type == "feature"))
  end

  def accepted(id, points) = story(id, points, "accepted")
  def started(id, points) = story(id, points, "started")
  def release(id) = story(id, nil, type: "release")
  def chore(id, state = "unstarted") = story(id, nil, state, type: "chore")

  def weeks(current, backlog, velocity)
    described_class.build(current:, backlog:, velocity:).weeks.to_h { |week| [ week.offset, week.stories.map(&:id) ] }
  end

  let(:current) { [ accepted(139, 3), story(142, 3, "delivered"), chore(145, "finished"), started(147, 2) ] }
  let(:backlog) { [ story(150, 5), story(151, 3), story(153, 3), release(200), chore(154), story(156, 2), story(157, 3) ] }

  it "cuts the Backlog of the reference screen where its velocity says" do
    expect(weeks(current, backlog, 8)).to eq(0 => [ 142, 145, 147 ], 1 => [ 150, 151 ], 2 => [ 153, 200, 154, 156, 157 ])
  end

  describe "what moved" do
    it "gives each other story that the change put in another week, as on the reference screen" do
      before = described_class.build(current:, backlog:, velocity: 8).offsets
      moved = backlog.insert(6, story(160, 3))
      after = described_class.build(current:, backlog: moved, velocity: 8).offsets

      expect(after[160]).to eq(2)
      expect(described_class.shifted(before:, after:, moved: 160)).to eq([ [ 157, 3 ] ])
    end

    it "leaves out the moved story and every story that kept its week" do
      before = { 1 => 1, 2 => 1, 3 => 2 }

      expect(described_class.shifted(before:, after: { 2 => 1, 3 => 1 }, moved: 1)).to eq([ [ 3, 1 ] ])
      expect(described_class.shifted(before:, after: before, moved: 2)).to eq([])
    end
  end

  describe "a release" do
    def arrival(backlog, current: [], velocity: 8) = described_class.build(current:, backlog:, velocity:).arrivals.values.first

    it "arrives with the last open story above it, which it names" do
      expect(described_class.build(current:, backlog:, velocity: 8).arrivals).to eq(200 => Plan::Arrival.new(week: 2, last: 153, blocked: []))
    end

    it "names the last story in order when two above it end the same week" do
      expect(arrival([ story(1, 1), story(2, 1), release(3) ])).to have_attributes(week: 1, last: 2)
    end

    it "arrives with Current when everything above it is there" do
      expect(arrival([ release(9) ], current: [ started(1, 3) ])).to have_attributes(week: 0, last: 1)
    end

    it "names every blocked story above it" do
      blocked = Stories::Domain::Facts.new(id: 5, estimate: 3, blocked: true)

      expect(arrival([ blocked, story(6, 2), release(7) ]).blocked).to eq([ 5 ])
    end

    it "sits in its place in the week where it arrives, and a ready one in the first later week" do
      plan = described_class.build(current: [ started(1, 8) ], backlog: [ release(2), story(3, 3), release(4) ], velocity: 8)

      expect(plan.later_weeks.to_h { |week| [ week.offset, week.stories.map(&:id) ] }).to eq(1 => [ 2, 3, 4 ])
    end

    it "is ready when nothing above it is open" do
      expect(arrival([ release(2), story(3, 2) ], current: [ accepted(1, 3) ])).to be_ready
    end

    it "is late by the weeks after the one that holds its date, and never without a date" do
      arrival = Plan::Arrival.new(week: 3, last: 1, blocked: [])

      expect([ arrival.weeks_late(1), arrival.weeks_late(3), arrival.weeks_late(5), arrival.weeks_late(nil) ]).to eq([ 2, 0, 0, 0 ])
      expect(Plan::Arrival.new(week: nil, last: nil, blocked: []).weeks_late(0)).to eq(0)
    end
  end

  it "pushes only the last story when another enters above it" do
    expect(weeks(current, backlog.insert(6, story(160, 3)), 8)).to include(2 => [ 153, 200, 154, 156, 160 ], 3 => [ 157 ])
  end

  it "starts the Backlog next week, also with room in this one and for stories without points" do
    expect(weeks([], [ chore(1), story(2, 5), chore(3) ], 8)).to eq(0 => [], 1 => [ 1, 2, 3 ])
  end

  it "uses the points left over in one week to finish the next story" do
    expect(weeks([], (1..5).map { |id| story(id, 5) }, 8)).to eq(0 => [], 1 => [ 1 ], 2 => [ 2, 3 ], 3 => [ 4 ], 4 => [ 5 ])
  end

  it "gives a large story the weeks it needs and hides those where nothing ends" do
    expect(weeks([], [ story(1, 8), story(2, 1) ], 3)).to eq(0 => [], 3 => [ 1, 2 ])
  end

  describe "the weeks it hides" do
    def gaps(current, backlog, velocity)
      described_class.build(current:, backlog:, velocity:).later_weeks.to_h do |week|
        [ week.offset, week.gap && [ week.gap.offsets, week.gap.current, week.gap.stories.map(&:id) ] ]
      end
    end

    it "says that Current above the velocity fills the next one, with the first story of the Backlog" do
      current = [ accepted(1, 3), started(2, 3), story(3, 3) ]
      expect(gaps(current, [ story(4, 3) ], 5)).to eq(2 => [ [ 1 ], true, [ 4 ] ])
    end

    it "says that a large story fills them on its own" do
      expect(gaps([], [ story(1, 8), story(2, 1) ], 3)).to eq(3 => [ [ 1, 2 ], false, [ 1 ] ])
    end

    it "names the hidden weeks on both sides of a week off, and not the week off" do
      plan = described_class.build(current: [], backlog: [ story(1, 8) ], velocity: 3, weeks_off: [ 2 ])
      expect(plan.later_weeks.to_h { |week| [ week.offset, week.gap&.offsets ] }).to eq(2 => nil, 4 => [ 1, 3 ])
    end

    it "has nothing to say when every week shows a story" do
      expect(gaps(current, backlog, 8).values).to all(be_nil)
    end
  end

  it "keeps in Current all that was chosen, in its order, and pushes the Backlog by what does not fit" do
    expect(weeks([ story(1, 8), started(2, 5) ], [ story(3, 3), story(4, 1) ], 8)).to eq(0 => [ 1, 2 ], 1 => [ 3 ], 2 => [ 4 ])
  end

  it "does not charge the next week for accepting more than the velocity" do
    expect(weeks([ accepted(1, 10) ], [ story(2, 8) ], 8)).to eq(0 => [], 1 => [ 2 ])
  end

  it "is an empty Current for an empty project" do
    expect(weeks([], [], 5)).to eq(0 => [])
  end

  describe "a week off" do
    def plan(backlog, weeks_off:, current: []) = described_class.build(current:, backlog:, velocity: 8, weeks_off:)

    it "holds no points, so what would end in it ends the next working week" do
      expect(plan(backlog, weeks_off: [ 2 ]).weeks.to_h { |week| [ week.offset, week.stories.map(&:id) ] })
        .to eq(0 => [], 1 => [ 150, 151 ], 2 => [], 3 => [ 153, 200, 154, 156, 157 ])
    end

    it "is shown between the weeks where stories end, and not after the last one" do
      weeks = plan(backlog, weeks_off: [ 1, 5 ]).weeks

      expect(weeks.map { |week| [ week.offset, week.off ] }).to eq([ [ 0, false ], [ 1, true ], [ 2, false ], [ 3, false ] ])
    end

    it "splits a story around it, painting nothing in it" do
      bars = plan([ story(1, 5), story(2, 5) ], weeks_off: [ 2 ]).weeks.to_h { |week| [ week.offset, week.bars.sum(&:points) ] }

      expect(bars).to eq(0 => 0, 1 => 8, 2 => 0, 3 => 2)
    end

    it "brings a release one week later when its last story jumps over it" do
      expect(plan(backlog, weeks_off: [ 2 ]).arrivals.fetch(200).week).to eq(3)
    end

    it "leaves Current as the owner chose it" do
      expect(plan([], current: [ story(1, 3) ], weeks_off: [ 1 ]).current.stories.map(&:id)).to eq([ 1 ])
    end
  end

  describe "what fits" do
    def fitting(backlog, room) = described_class.fitting(backlog, room:).map(&:id)

    it "is the top of the Backlog until a story is too large, and jumps over nothing" do
      expect(fitting([ story(1, 3), chore(2), story(3, 2), story(4, 5), story(5, 0) ], 6)).to eq([ 1, 2, 3 ])
    end

    it "ends in a story with points, because any number of the others would fit" do
      expect(fitting([ chore(1), story(2, 3), chore(3), chore(4) ], 8)).to eq([ 1, 2 ])
      expect(fitting([ chore(1), chore(2) ], 8)).to be_empty
      expect(fitting([ story(1, 1) ], -2)).to be_empty
    end
  end

  describe "the pace bar" do
    def bars(current, backlog, velocity, offset)
      week = described_class.build(current:, backlog:, velocity:).weeks.find { |candidate| candidate.offset == offset }
      week.bars.map { |bar| [ bar.state, bar.points ] }
    end

    it "groups points by story and tells accepted, in progress and planned apart" do
      expect(bars(current, backlog, 8, 0)).to eq([ [ :accepted, 3 ], [ :in_progress, 3 ], [ :in_progress, 2 ] ])
      expect(bars(current, backlog, 8, 1)).to eq([ [ :planned, 5 ], [ :planned, 3 ] ])
    end

    it "splits a story of the Backlog between the weeks that its points take" do
      stories = [ story(1, 5), story(2, 5) ]

      expect(bars([], stories, 8, 1)).to eq([ [ :planned, 5 ], [ :planned, 3 ] ])
      expect(bars([], stories, 8, 2)).to eq([ [ :planned, 2 ] ])
    end

    it "shows every point of Current, even above the velocity" do
      week = described_class.build(current: [ accepted(1, 10), story(2, 5) ], backlog: [], velocity: 8).current

      expect(week).to have_attributes(accepted_points: 10, planned_points: 15)
    end
  end
end
