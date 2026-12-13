require "domain_helper"

RSpec.describe Plan do
  def story(id, points, state = "unstarted", type: "feature")
    Stories::Domain::Facts.new(id:, type:, state:, estimate: (points if type == "feature"))
  end

  def accepted(id, points) = story(id, points, "accepted")
  def started(id, points) = story(id, points, "started")
  def release(id) = story(id, nil, type: "release")
  def chore(id, state = "unstarted") = story(id, nil, state, type: "chore")

  def weeks(stories, velocity)
    described_class.build(stories, velocity:).weeks.to_h { |week| [ week.offset, week.stories.map(&:id) ] }
  end

  let(:cafeteria) do
    [ accepted(139, 3), story(142, 3, "delivered"), chore(145, "finished"), started(147, 2), story(150, 5), story(151, 3),
      story(153, 3), release(200), chore(154), story(156, 2), story(157, 3) ]
  end

  it "cuts the Backlog of the reference screen where its velocity says" do
    expect(weeks(cafeteria, 8)).to eq(0 => [ 142, 145, 147 ], 1 => [ 150, 151 ], 2 => [ 153, 154, 156, 157 ])
  end

  it "brings a release with the last open story above it" do
    expect(described_class.build(cafeteria, velocity: 8).arrivals).to eq(200 => 2)
  end

  it "says a release is ready when nothing above it is open" do
    expect(described_class.build([ accepted(1, 3), release(2), story(3, 2) ], velocity: 8).arrivals).to eq(2 => nil)
  end

  it "pushes only the last story when another enters above it" do
    expect(weeks(cafeteria.insert(10, story(160, 3)), 8)).to include(2 => [ 153, 154, 156, 160 ], 3 => [ 157 ])
  end

  it "uses the points left over in one week to finish the next story" do
    expect(weeks((1..5).map { |id| story(id, 5) }, 8)).to eq(0 => [ 1 ], 1 => [ 2, 3 ], 2 => [ 4 ], 3 => [ 5 ])
  end

  it "gives a large story the weeks it needs and hides those where nothing ends" do
    expect(weeks([ story(1, 8), story(2, 1) ], 3)).to eq(0 => [], 2 => [ 1, 2 ])
  end

  it "keeps work in progress in Current even when its points fall later" do
    expect(weeks([ started(1, 8), started(2, 5), story(3, 3) ], 8)).to eq(0 => [ 1, 2 ], 1 => [ 3 ])
  end

  it "does not charge the next week for accepting more than the velocity" do
    expect(weeks([ accepted(1, 10), story(2, 5) ], 8)).to eq(0 => [], 1 => [ 2 ])
  end

  it "takes what is in progress before the Backlog, whatever its place" do
    expect(weeks([ story(1, 5), started(2, 3) ], 5)).to eq(0 => [ 2 ], 1 => [ 1 ])
  end

  it "matches the two other reference projects" do
    pendientes = [ accepted(19, 3), started(24, 2), chore(26), chore(27), story(28, 3), story(29, 3), release(300), story(30, 2) ]
    recetario = [ accepted(60, 2), started(61, 1), story(63, 2), story(64, 1), story(65, 3) ]

    expect(weeks(pendientes, 6)).to eq(0 => [ 24, 26, 27 ], 1 => [ 28, 29 ], 2 => [ 30 ])
    expect(described_class.build(pendientes, velocity: 6).arrivals).to eq(300 => 1)
    expect(weeks(recetario, 3)).to eq(0 => [ 61 ], 1 => [ 63, 64 ], 2 => [ 65 ])
  end

  it "is an empty Current for an empty project" do
    expect(weeks([], 5)).to eq(0 => [])
  end

  describe "the pace bar" do
    def bars(stories, velocity, offset)
      week = described_class.build(stories, velocity:).weeks.find { |candidate| candidate.offset == offset }
      week.bars.map { |bar| [ bar.state, bar.points ] }
    end

    it "groups points by story and tells accepted, in progress and planned apart" do
      expect(bars(cafeteria, 8, 0)).to eq([ [ :accepted, 3 ], [ :in_progress, 3 ], [ :in_progress, 2 ] ])
      expect(bars(cafeteria, 8, 1)).to eq([ [ :planned, 5 ], [ :planned, 3 ] ])
    end

    it "splits a story between the weeks that its points take" do
      stories = [ story(1, 5), story(2, 5) ]

      expect(bars(stories, 8, 0)).to eq([ [ :planned, 5 ], [ :planned, 3 ] ])
      expect(bars(stories, 8, 1)).to eq([ [ :planned, 2 ] ])
    end

    it "shows every accepted point, even above the velocity" do
      current = described_class.build([ accepted(1, 10), story(2, 5) ], velocity: 8).current

      expect(current).to have_attributes(accepted_points: 10, planned_points: 10)
    end
  end
end
