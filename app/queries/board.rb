# What the project screen shows: Current, the Backlog cut into weeks, and the Icebox.
class Board
  attr_reader :project, :today

  def initialize(project, today:)
    @project = project
    @today = today
  end

  def velocity
    @velocity ||= Velocity.calculate(
      starting: project.starting_velocity, project_began_on: project.began_on, today:,
      points_by_week:, skipped: paused_weeks + weeks_off
    )
  end

  # Without a forecast the Backlog is one list: nobody can say in which week each story ends.
  def forecast?
    !project.paused? && !velocity.idle
  end

  def iteration(offset)
    Iteration.on(today, project_began_on: project.began_on).later(offset)
  end

  def current
    plan.current
  end

  def in_progress
    current.stories.select(&:in_progress?)
  end

  # Who took a story in progress as far as it is.
  def working_on(story)
    @working_on ||= Journal::Queries::WorkingOn.of(in_progress.map(&:id))
    @working_on[story.id]
  end

  # The note with the result of the review given after the last delivery of a story in Delivered, as Cycle y Review
  # shows it. Nil before one.
  def review_of(story) = waiting_of(story)&.review

  # Since when a story in Delivered waits for the owner. Nil when its history does not say it.
  def delivered_since(story) = waiting_of(story)&.since

  # The first story of the plan that can start.
  def next_up
    (current.stories + backlog).find { |story| story.unstarted? && !story.blocked }
  end

  # What cannot start. A story in progress is not here: its blocker only warns.
  def blocked
    (current.stories + backlog).select { |story| story.unstarted? && story.blocked }
  end

  # The labels of the project by name, each with how many stories in the panels have it.
  def labels
    counts = StoryLabel.joins(:story).merge(Story.kept).where(label: project.labels).group(:label_id).count
    project.labels.map { |label| [ label, counts.fetch(label.id, 0) ] }
  end

  # Each epic in its order, with the points of its stories by how far along they are (rule 31). Ideas in the Icebox are
  # counted apart, and ends_on is the last day of the week of its last story in the plan, without dates nil.
  EpicSummary = Data.define(:epic, :accepted, :in_progress, :planned, :ideas, :blocked, :ends_on) do
    def total = accepted + in_progress + planned
  end

  def epics
    stories = project.stories.kept.where.not(epic_id: nil).includes(:blockers).group_by(&:epic_id)
    project.epics.map { |epic| summary_of(epic, stories.fetch(epic.id, [])) }
  end

  def later_weeks
    plan.later_weeks
  end

  def unplanned
    forecast? ? [] : backlog
  end

  def icebox
    facts_in("icebox")
  end

  # What the owner can bring to this week with one button.
  def fitting
    forecast? ? Plan.fitting(backlog, room: velocity.points - current.planned_points) : []
  end

  # When a release would arrive and how late, in days and iterations (rule 17). Nil without dates, or in the Icebox.
  # due_passed: the date is before this week, so no iteration that could still hold it is named.
  Forecast = Data.define(:ready, :day, :weeks_late, :last, :blocked, :due_iteration, :due_off, :due_passed)

  def forecast_of(release)
    arrival = (plan.arrivals[release.id] if forecast?) or return
    due = release.release_on && (Iteration.monday_of(release.release_on) - Iteration.monday_of(today)).to_i / 7

    Forecast.new(
      ready: arrival.ready?, day: (iteration(arrival.week).ends_on unless arrival.ready?), weeks_late: arrival.weeks_late(due),
      last: arrival.last && by_id[arrival.last], blocked: arrival.blocked.map { |id| by_id[id] },
      due_iteration: due && iteration(due).number, due_off: !due.nil? && later_weeks_off.include?(due), due_passed: !due.nil? && due.negative?
    )
  end

  DONE_ITERATIONS = 12

  # What was accepted in the last iterations before this one, by offset, the latest first (the Done panel). It stops at
  # a quarter, so the board does not grow with its history. An archived story is not shown, though its points count.
  def done
    this_week = Iteration.monday_of(today)
    @done ||= project.stories.kept.accepted.where(accepted_on: (this_week - DONE_ITERATIONS * 7)...this_week).includes(:blockers, :labels, :epic)
                     .order(:accepted_on, :id).group_by { |story| (Iteration.monday_of(story.accepted_on) - this_week).to_i / 7 }
                     .sort_by { |offset, _| -offset }.to_h
  end

  # The Monday of the last iteration that Done shows, when something was accepted before it.
  def done_before
    first = Iteration.monday_of(today) - DONE_ITERATIONS * 7
    first if project.stories.kept.accepted.exists?(accepted_on: ...first)
  end

  # The week of every story of the plan, by id. Empty without dates, where no story has one.
  def offsets
    forecast? ? plan.offsets : {}
  end

  def week_of(story)
    plan.week_of(story.id)
  end

  def record(facts)
    by_id.fetch(facts.id)
  end

  # Where a story lands one place up and one place down. Nil at either end, which in Current is the end of its state.
  def places_around(story)
    peers = facts_in(story.list).reject(&:accepted?)
    peers = peers.select { |other| other.state == story.state } if story.list == "current"
    ids = peers.map(&:id)
    index = ids.index(story.id) or return {}

    { up: (index > 1 ? ids[index - 2] : :top if index.positive?), down: ids[index + 1] }.compact
  end

  def empty?
    project.stories.none?
  end

  private

  def waiting_of(story)
    return unless story.state == "delivered"

    @waiting ||= ReviewQueue.new(project.stories).delivered.index_by { |waiting| waiting.story.id }
    @waiting[story.id]
  end

  def summary_of(epic, stories)
    accepted, open = stories.partition { |story| story.state == "accepted" }
    ideas, in_plan = open.partition { |story| story.list == "icebox" }
    started, waiting = in_plan.partition { |story| story.state != "unstarted" }
    weeks = in_plan.map { |story| offsets[story.id] }

    EpicSummary.new(
      epic:, accepted: points(accepted), in_progress: points(started), planned: points(waiting), ideas: ideas.size,
      blocked: waiting.count { |story| story.blockers.any? }, ends_on: (iteration(weeks.max).ends_on if weeks.any? && weeks.none?(&:nil?))
    )
  end

  def points(stories) = stories.sum { |story| story.estimate.to_i }

  def plan
    @plan ||= Plan.build(current: facts_in("current"), backlog: forecast? ? backlog : [], velocity: velocity.points, weeks_off: later_weeks_off)
  end

  def weeks_off
    @weeks_off ||= WeekOff.mondays
  end

  # As offsets from this week, which is 0.
  def later_weeks_off
    this_week = Iteration.monday_of(today)
    weeks_off.select { |monday| monday > this_week }.map { |monday| (monday - this_week).to_i / 7 }
  end

  def backlog
    facts_in("backlog")
  end

  def facts_in(list)
    @facts ||= kept.group_by(&:list).transform_values { |stories| stories.map(&:facts) }
    @facts.fetch(list, [])
  end

  def by_id
    @by_id ||= kept.index_by(&:id)
  end

  def kept
    @kept ||= project.stories.kept.where("accepted_on IS NULL OR accepted_on >= ?", Iteration.monday_of(today)).includes(:labels, :epic, blockers: { blocking_story: :project }).in_order.to_a
  end

  # Archived stories count too: their points were accepted.
  def points_by_week
    project.stories.accepted.group("date_trunc('week', accepted_on)::date").sum(:estimate)
  end

  def paused_weeks
    project.pauses.flat_map do |pause|
      (Iteration.monday_of(pause.paused_on)..(pause.resumed_on || today)).step(7).to_a
    end
  end
end
