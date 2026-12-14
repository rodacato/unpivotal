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
      points_by_week:, skipped: paused_weeks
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

  # The first story of the plan that nobody has started.
  def next_up
    facts.find(&:unstarted?)
  end

  def later_weeks
    plan.later_weeks
  end

  def unplanned
    forecast? ? [] : facts.select(&:unstarted?)
  end

  def icebox
    @icebox ||= kept.select { |story| story.list == "icebox" }.map(&:facts)
  end

  def week_of(story)
    plan.week_of(story.id)
  end

  def record(facts)
    by_id.fetch(facts.id)
  end

  # The story a newcomer to the top of the Backlog panel would go after.
  def last_unstarted_in_current
    current.stories.select(&:unstarted?).last&.id
  end

  # Where an unstarted story lands one place up and one place down. Nil at either end.
  def places_around(story)
    ids = (story.icebox? ? icebox : facts.select(&:unstarted?)).map(&:id)
    index = ids.index(story.id) or return {}

    { up: (index > 1 ? ids[index - 2] : :top if index.positive?), down: ids[index + 1] }.compact
  end

  def empty?
    project.stories.none?
  end

  private

  def plan
    @plan ||= Plan.build(forecast? ? facts : facts.reject(&:unstarted?), velocity: velocity.points)
  end

  def facts
    @facts ||= kept.select { |story| story.list == "backlog" }.map(&:facts)
  end

  def by_id
    @by_id ||= kept.index_by(&:id)
  end

  def kept
    @kept ||= project.stories.kept.where("accepted_on IS NULL OR accepted_on >= ?", Iteration.monday_of(today)).in_order.to_a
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
