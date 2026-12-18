require "domain_helper"

RSpec.describe Velocity do
  # The project began on Wednesday 4 November, so its first whole week starts on the 9th.
  def velocity(points, today: Date.new(2026, 12, 10), **options)
    weeks = points.transform_keys { |day| Date.new(2026, day.fdiv(100).floor, day % 100) }
    described_class.calculate(starting: 5, project_began_on: Date.new(2026, 11, 4), today:, points_by_week: weeks, **options)
  end

  it "is the mean of the last three closed weeks, rounded down" do
    expect(velocity({ 1109 => 40, 1116 => 8, 1123 => 9, 1130 => 9 }).points).to eq(8)
  end

  it "leaves out this week, which has not closed" do
    expect(velocity({ 1116 => 6, 1123 => 6, 1130 => 6, 1207 => 30 }).points).to eq(6)
  end

  it "is the starting velocity before any week counts, and says so" do
    expect(velocity({}, today: Date.new(2026, 11, 5))).to have_attributes(points: 5, still_starting: true, idle: false)
  end

  it "is the first closed week alone once it counts, without the starting velocity" do
    expect(velocity({ 1109 => 40 }, today: Date.new(2026, 11, 16))).to have_attributes(points: 40, still_starting: false)
  end

  it "is the mean of two closed weeks while only two count" do
    expect(velocity({ 1109 => 8, 1116 => 3 }, today: Date.new(2026, 11, 23)).points).to eq(5)
  end

  it "says it is still settling while one or two weeks count, and no longer once three do" do
    settling = [ Date.new(2026, 11, 16), Date.new(2026, 11, 23), Date.new(2026, 11, 30) ].map { |today| velocity({}, today:).still_settling }

    expect(settling).to eq([ true, true, false ])
    expect(velocity({}, today: Date.new(2026, 11, 5)).still_settling).to be(false)
  end

  it "drops to one after a first closed week at zero, with its rhythm kept until three" do
    expect(velocity({}, today: Date.new(2026, 11, 16))).to have_attributes(points: 1, still_starting: false, idle: false)
  end

  it "does not count the partial first week" do
    expect(velocity({ 1102 => 30 }, today: Date.new(2026, 11, 9)).points).to eq(5)
  end

  it "counts a closed week with nothing accepted as zero" do
    expect(velocity({ 1116 => 9, 1130 => 9 }).points).to eq(6)
  end

  it "skips the weeks that do not count and reaches further back" do
    skipped = [ Date.new(2026, 11, 23) ]

    expect(velocity({ 1109 => 3, 1116 => 9, 1123 => 0, 1130 => 9 }, skipped:).points).to eq(7)
  end

  it "keeps the starting velocity while every closed week is off" do
    skipped = [ Date.new(2026, 11, 9) ]

    expect(velocity({}, today: Date.new(2026, 11, 16), skipped:)).to have_attributes(points: 5, still_starting: true)
  end

  it "has no recent rhythm after three weeks at zero, and is never below one" do
    expect(velocity({ 1109 => 9 })).to have_attributes(points: 1, idle: true)
  end

  it "keeps its rhythm with only two weeks at zero" do
    expect(velocity({ 1116 => 3 }).idle).to be(false)
  end
end
