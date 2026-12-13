# Lays the points of a project end to end, as many per week as its velocity. A story belongs to the
# week where its last point falls. Weeks count from 0, which is Current.
Plan = Data.define(:weeks, :arrivals) do
  # stories come in Backlog order, without those accepted in an earlier iteration.
  def self.build(stories, velocity:)
    accepted, open = stories.partition(&:accepted?)
    in_progress, unstarted = open.reject(&:release?).partition(&:in_progress?)
    laid = lay(in_progress + unstarted, velocity:, already_used: [ accepted.sum(&:points), velocity ].min)

    new(
      weeks: weeks_from(accepted:, in_progress:, unstarted:, laid:),
      arrivals: arrivals_of(stories, laid)
    )
  end

  def self.lay(stories, velocity:, already_used:)
    cursor = already_used
    stories.to_h do |story|
      first = cursor
      cursor += story.points
      [ story.id, Plan::Laid.new(story:, week: [ (cursor - 1) / velocity, 0 ].max, point_weeks: (first...cursor).map { |point| point / velocity }) ]
    end
  end

  def self.weeks_from(accepted:, in_progress:, unstarted:, laid:)
    planned = unstarted.group_by { |story| laid.fetch(story.id).week }
    planned[0] = in_progress + planned.fetch(0, [])

    planned.sort.map do |offset, stories|
      bars = laid.values.filter_map { |item| item.bar_in(offset) }
      bars = accepted_bars(accepted) + bars if offset.zero?
      Plan::Week.new(offset:, accepted: offset.zero? ? accepted : [], stories:, bars:)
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

  private_class_method :lay, :weeks_from, :accepted_bars, :arrivals_of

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
