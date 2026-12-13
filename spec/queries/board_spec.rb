require "rails_helper"

RSpec.describe Board do
  let(:today) { Date.new(2026, 12, 10) }
  let(:project) { create_project(began_on: Date.new(2026, 9, 9), starting_velocity: 5) }

  def board(on: today) = described_class.new(Project.find(project.id), today: on)
  def accept(points, on:) = take(add_story(project, points:), "start", "finish", "deliver", "accept", now: on.in_time_zone.noon)

  it "takes its velocity from what was accepted in the last three closed weeks" do
    { Date.new(2026, 11, 16) => 8, Date.new(2026, 11, 29) => 8, Date.new(2026, 12, 6) => 8, today => 3 }.each do |day, points|
      accept(points, on: day)
    end

    expect(board.velocity).to have_attributes(points: 8, still_includes_starting: false)
    expect(board.current.accepted_points).to eq(3)
    expect(board.iteration(0)).to have_attributes(number: 14, starts_on: Date.new(2026, 12, 7))
  end

  it "does not count the weeks touched by a pause" do
    accept(5, on: Date.new(2026, 11, 10))
    accept(5, on: Date.new(2026, 11, 17))
    accept(5, on: Date.new(2026, 12, 1))
    project.pauses.create!(paused_on: Date.new(2026, 11, 25), resumed_on: Date.new(2026, 11, 26))

    expect(board.velocity.points).to eq(5)
  end

  it "shows the Backlog as one list while the project is paused, and Current keeps what is in progress" do
    take(add_story(project, "En curso"), "start")
    add_story(project, "Después")
    project.pauses.create!(paused_on: today)

    expect(board.forecast?).to be(false)
    expect(board.current.stories.map { |story| board.record(story).title }).to eq([ "En curso" ])
    expect(board.later_weeks).to be_empty
    expect(board.unplanned.map { |story| board.record(story).title }).to eq([ "Después" ])
  end

  it "gives no weeks after three idle ones" do
    expect(board.velocity.idle).to be(true)
    expect(board.forecast?).to be(false)
  end

  it "leaves out what was accepted in earlier weeks and what is archived" do
    accept(8, on: Date.new(2026, 12, 4))
    ArchiveStory.call(add_story(project, "Archivada", panel: "icebox"), actor: "owner")

    expect(board.current.accepted).to be_empty
    expect(board.icebox).to be_empty
  end
end
