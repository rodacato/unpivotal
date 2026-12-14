# Lays the points of a project end to end, as many per week as its velocity. A story of the Backlog belongs to the week
# where its last point falls. Weeks count from 0, which is Current.
Plan = Data.define(:weeks, :arrivals) do
  # current holds what the owner chose for this week, with what was accepted in it. backlog comes after. Both in order.
  def self.build(current:, backlog:, velocity:)
    accepted, chosen = current.partition(&:accepted?)
    used = [ accepted.sum(&:points), velocity ].min
    laid = lay(chosen, velocity:, from: used)
    used += chosen.sum(&:points)
    laid.merge!(lay(backlog, velocity:, from: [ used, velocity ].max, first_week: 1))

    new(
      weeks: [ this_week(accepted, chosen), *later_weeks_from(backlog, laid) ],
      arrivals: arrivals_of(current + backlog, laid)
    )
  end

  # The top of the Backlog that fits in the room left, up to the last story with points: those without any always fit.
  def self.fitting(backlog, room:)
    fits = backlog.take_while { |story| !story.release? && (room -= story.points) >= 0 }
    fits.reverse.drop_while { |story| story.points.zero? }.reverse
  end

  def self.lay(stories, velocity:, from:, first_week: 0)
    cursor = from
    stories.reject(&:release?).to_h do |story|
      first = cursor
      cursor += story.points
      [ story.id, Plan::Laid.new(story:, week: [ (cursor - 1) / velocity, first_week ].max, point_weeks: (first...cursor).map { |point| point / velocity }) ]
    end
  end

  def self.this_week(accepted, chosen)
    bars = chosen.reject { |story| story.points.zero? }
                 .map { |story| Plan::Bar.new(state: story.in_progress? ? :in_progress : :planned, points: story.points) }
    Plan::Week.new(offset: 0, accepted:, stories: chosen, bars: accepted_bars(accepted) + bars)
  end

  def self.later_weeks_from(backlog, laid)
    backlog.reject(&:release?).group_by { |story| laid.fetch(story.id).week }.sort.map do |offset, stories|
      Plan::Week.new(offset:, accepted: [], stories:, bars: laid.values.filter_map { |item| item.bar_in(offset) })
    end
  end

  def self.accepted_bars(accepted)
    accepted.reject { |story| story.points.zero? }.map { |story| Plan::Bar.new(state: :accepted, points: story.points) }
  end

  # A release arrives with the last open story above it. Without one, it is ready: nil.
  def self.arrivals_of(stories, laid)
    stories.each_with_index.select { |story, _| story.release? && !story.accepted? }.to_h do |release, index|
      [ release.id, stories.first(index).filter_map { |story| laid[story.id]&.week }.max ]
    end
  end

  private_class_method :lay, :this_week, :later_weeks_from, :accepted_bars, :arrivals_of

  def current
    weeks.first
  end

  def later_weeks
    weeks.drop(1)
  end

  def week_of(story_id)
    weeks.find { |week| week.stories.any? { |story| story.id == story_id } }&.offset
  end
end

# The points of one story inside one week of the pace bar.
Plan::Bar = Data.define(:state, :points)

Plan::Week = Data.define(:offset, :accepted, :stories, :bars) do
  def accepted_points
    accepted.sum(&:points)
  end

  def planned_points
    bars.sum(&:points)
  end

  # Work in progress that the bar cannot show, because none of it has points.
  def in_progress_without_points
    in_progress = stories.select(&:in_progress?)
    in_progress.sum(&:points).zero? ? in_progress.size : 0
  end
end

Plan::Laid = Data.define(:story, :week, :point_weeks) do
  def bar_in(offset)
    points = point_weeks.count(offset)
    Plan::Bar.new(state: story.in_progress? ? :in_progress : :planned, points:) if points.positive?
  end
end
