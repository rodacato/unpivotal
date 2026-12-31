# How long stories take in each stage, week by week, over one project, one space or all. It reads the history and changes
# nothing.
class CyclePage
  Cycle = Journal::Domain::Cycle
  WEEKS = 6
  SLOWEST = 20
  # The kinds that can end a stage, which say what stories have something to show.
  ENDINGS = %w[delivered accepted rejected].freeze

  # The medians of one week, by stage, and how many stages ended in it.
  Week = Data.define(:monday, :medians, :counts)
  # One story, the seconds it spent in each stage that ended in these weeks, and its rejects.
  Row = Data.define(:story, :seconds, :rejections) do
    def total = seconds.values.sum
  end

  attr_reader :space, :project

  def initialize(space:, project:, today:)
    @space = space
    @project = project
    @mondays = (0...WEEKS).map { |back| Iteration.monday_of(today) - back * 7 }
  end

  # The latest week first.
  def weeks
    @weeks ||= begin
      by_week = stages.group_by { |stage| Iteration.monday_of(stage.ended_on) }
      @mondays.map do |monday|
        by_stage = Cycle::STAGES.to_h { |name| [ name, by_week.fetch(monday, []).select { |stage| stage.name == name }.map(&:seconds) ] }
        Week.new(monday:, medians: by_stage.transform_values { |seconds| Cycle.median(seconds) }, counts: by_stage.transform_values(&:size))
      end
    end
  end

  def slowest
    rejections = Cycle.rejections(steps)
    rows = stages.group_by(&:story_id).map do |story_id, story_stages|
      seconds = story_stages.group_by(&:name).transform_values { |same| same.sum(&:seconds) }
      Row.new(story: stories_by_id.fetch(story_id), seconds:, rejections: rejections.fetch(story_id, 0))
    end
    rows.sort_by { |row| -row.total }.first(SLOWEST)
  end

  # The longest median of each stage in these weeks, so its bars are measured against it.
  def longest
    @longest ||= Cycle::STAGES.to_h { |name| [ name, weeks.filter_map { |week| week.medians[name] }.max ] }
  end

  def empty? = stages.empty?

  # A paused project leaves My work (rule 13), so what waits in it is told only when the owner chose that project.
  def queue
    @queue ||= ReviewQueue.new(project ? stories : stories.where.not(project_id: ProjectPause.where(resumed_on: nil).select(:project_id)))
  end

  # What each agent and model delivered in these weeks, by name and never by how it went.
  def agents
    @agents ||= Journal::Domain::Deliveries.by_agent(steps, since: @mondays.last)
  end

  # What the page can narrow to: the projects of its space, or of every space.
  def projects
    (space ? space.projects : Project.all).active.includes(:space).order(:name)
  end

  private

  def stages
    @stages ||= Cycle.stages(steps).select { |stage| stage.ended_on >= @mondays.last }
  end

  # The whole history of each story that ended a stage in these weeks, because the stage may have begun long before.
  def steps
    @steps ||= begin
      ended = Event.where(kind: ENDINGS, created_at: @mondays.last.in_time_zone.., story_id: stories.select(:id)).select(:story_id)
      # An import replays a story's steps in one second; they say nothing of how long it took.
      Event.where(story_id: ended).where.not(kind: Journal::Domain::Progress::NEVER_UNDONE).where.not(actor: Actor::UNCOUNTED).order(:id).map do |event|
        Cycle::Step.new(story_id: event.story_id, kind: event.kind, at: event.created_at, on: event.created_at.to_date,
                        unstarted: event.data.dig("after", "state") == "unstarted",
                        finishes: event.kind == "delivered" && event.data.dig("before", "state") == "started", actor: Actor.of(event))
      end
    end
  end

  def stories_by_id
    @stories_by_id ||= stories.where(id: stages.map(&:story_id)).includes(project: :space).index_by(&:id)
  end

  def stories
    return project.stories if project

    # An archived project leaves every list (rule 13).
    Story.where(project_id: (space ? space.projects : Project).active.select(:id))
  end
end
