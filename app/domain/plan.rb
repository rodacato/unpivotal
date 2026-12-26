# Lays the points of a project end to end, as many per week as its velocity. A story of the Backlog belongs to the week
# where its last point falls. Weeks count from 0, which is Current.
Plan = Data.define(:weeks, :arrivals) do
  # current holds what the owner chose for this week, with what was accepted in it. backlog comes after. Both in order.
  # weeks_off holds the offsets of later weeks that hold no points.
  def self.build(current:, backlog:, velocity:, weeks_off: [])
    accepted, chosen = current.partition(&:accepted?)
    used = [ accepted.sum(&:points), velocity ].min
    laid = lay(chosen, velocity:, from: used)
    used += chosen.sum(&:points)
    laid.merge!(lay(backlog, velocity:, from: [ used, velocity ].max, first_week: 1))
    laid.transform_values! { |item| item.on_calendar(Plan::Calendar.new(weeks_off)) }
    arrivals = arrivals_of(current + backlog, laid)

    new(weeks: [ this_week(accepted, chosen), *later_weeks_from(backlog, laid, weeks_off, arrivals) ], arrivals:)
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
    Plan::Week.new(offset: 0, accepted:, stories: chosen, bars: accepted_bars(accepted) + bars, off: false, gap: nil)
  end

  # A week off is shown when something arrives in it or later: it explains the gap. After the last one it says nothing. A release sits in
  # the week where it arrives, in its place in the order; one that arrives this week, or is ready, in the first later one.
  def self.later_weeks_from(backlog, laid, weeks_off, arrivals)
    ending = backlog.group_by { |story| story.release? ? [ arrivals.fetch(story.id).week.to_i, 1 ].max : laid.fetch(story.id).week }
    last = ending.keys.max.to_i
    off = weeks_off.select { |offset| offset.positive? && offset <= last }.to_h { |offset| [ offset, [] ] }
    after = 0
    off.merge(ending).sort.map do |offset, stories|
      unless off.key?(offset)
        gap = gap_before(offset, after:, laid:, backlog:, weeks_off:)
        after = offset
      end
      Plan::Week.new(offset:, accepted: [], stories:, bars: laid.values.filter_map { |item| item.bar_in(offset) }, off: off.key?(offset), gap:)
    end
  end

  # The weeks above a shown one, back to the shown one before, that rule 16 hides, and whose points fill them. Those
  # points end in the shown week, because stories are laid end to end, or are what Current holds above the velocity.
  def self.gap_before(offset, after:, laid:, backlog:, weeks_off:)
    hidden = ((after + 1)...offset).to_a - weeks_off
    return if hidden.empty?

    filling = laid.values.select { |item| item.point_weeks.intersect?(hidden) }
    planned = backlog.map(&:id)
    Plan::Gap.new(offsets: hidden, current: filling.any? { |item| !planned.include?(item.story.id) },
                  stories: filling.map(&:story).select { |story| planned.include?(story.id) })
  end

  def self.accepted_bars(accepted)
    accepted.reject { |story| story.points.zero? }.map { |story| Plan::Bar.new(state: :accepted, points: story.points) }
  end

  # A release arrives with the last open story above it, which is also its cause with any blocked one (rule 17).
  def self.arrivals_of(stories, laid)
    stories.each_with_index.select { |story, _| story.release? && !story.accepted? }.to_h do |release, index|
      open = stories.first(index).select { |story| laid.key?(story.id) && !story.accepted? }
      last = open.max_by.with_index { |story, place| [ laid.fetch(story.id).week, place ] }
      [ release.id, Plan::Arrival.new(week: last && laid.fetch(last.id).week, last: last&.id, blocked: open.select(&:blocked).map(&:id)) ]
    end
  end

  private_class_method :lay, :this_week, :later_weeks_from, :gap_before, :accepted_bars, :arrivals_of

  def current
    weeks.first
  end

  def later_weeks
    weeks.drop(1)
  end

  def week_of(story_id)
    weeks.find { |week| week.stories.any? { |story| story.id == story_id } }&.offset
  end

  # The offset of every story that the plan places, by its id.
  def offsets
    weeks.flat_map { |week| week.stories.map { |story| [ story.id, week.offset ] } }.to_h
  end

  # After a change to the moved story: every other story that the plan put in another week, in plan order, as
  # [id, offset]. One that entered or left the plan with it is not counted.
  def self.shifted(before:, after:, moved:)
    after.select { |id, offset| id != moved && before.key?(id) && before[id] != offset }.to_a
  end
end

# Where a release arrives: the week of the last open story above it, which is that story, and the blocked ones above.
# Without one open above, week and last are nil: it is ready to accept.
Plan::Arrival = Data.define(:week, :last, :blocked) do
  def ready? = week.nil?

  # Weeks after the one that holds its date, or 0. due is that week's offset, nil without a date.
  def weeks_late(due)
    return 0 if ready? || due.nil?

    [ week - due, 0 ].max
  end
end

# The points of one story inside one week of the pace bar.
Plan::Bar = Data.define(:state, :points)

# Points are laid in working weeks: 0 is Current, then the later weeks that are not off. This finds the offset of each.
Plan::Calendar = Data.define(:weeks_off) do
  def offset_of(working_week)
    return working_week if working_week.zero?

    (1..).lazy.reject { |offset| weeks_off.include?(offset) }.first(working_week).last
  end
end

# Weeks that no story ends in (rule 16), by offset, and what fills them: Current above the velocity, stories of the Backlog.
Plan::Gap = Data.define(:offsets, :current, :stories)

# gap: the hidden weeks just above this one, or nil.
Plan::Week = Data.define(:offset, :accepted, :stories, :bars, :off, :gap) do
  def accepted_points
    accepted.sum(&:points)
  end

  def planned_points
    bars.sum(&:points)
  end

  def open_points
    bars.reject { |bar| bar.state == :accepted }.sum(&:points)
  end

  # Work in progress that the bar cannot show, because none of it has points.
  def in_progress_without_points
    in_progress = stories.select(&:in_progress?)
    in_progress.sum(&:points).zero? ? in_progress.size : 0
  end
end

Plan::Laid = Data.define(:story, :week, :point_weeks) do
  def on_calendar(calendar)
    with(week: calendar.offset_of(week), point_weeks: point_weeks.map { |working_week| calendar.offset_of(working_week) })
  end

  def bar_in(offset)
    points = point_weeks.count(offset)
    Plan::Bar.new(state: story.in_progress? ? :in_progress : :planned, points:) if points.positive?
  end
end
