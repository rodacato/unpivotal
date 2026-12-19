# What needs the owner in one space, or in all of them, and how each project is going. A paused or archived project is not here.
class MyWork
  Entry = Data.define(:story, :board) do
    def record = board.record(story)
    def project = board.project
  end

  attr_reader :space

  def initialize(space:, today:)
    @space = space
    @today = today
  end

  # One per project, ordered as in the menu of projects.
  def boards
    @boards ||= projects.reject(&:paused?).map { |project| Board.new(project, today: @today) }
  end

  def left_off
    Journal::Queries::WhereILeftOff.call(project_id: boards.map { |board| board.project.id })
  end

  def to_decide
    in_progress.select { |entry| entry.story.state == "delivered" }
  end

  def to_finish
    in_progress - to_decide
  end

  def blocked
    boards.flat_map { |board| board.blocked.map { |story| Entry.new(story:, board:) } }
  end

  def next_up
    boards.filter_map { |board| Entry.new(story: board.next_up, board:) if board.next_up }
  end

  # Whether every story on the list is of the same project, so that a row need not name it.
  def one_project?
    listed_projects.size <= 1
  end

  def only_project
    listed_projects.first if one_project?
  end

  def week
    Iteration.on(@today, project_began_on: @today)
  end

  private

  def listed_projects
    @listed_projects ||= (in_progress + blocked + next_up).map(&:project).uniq(&:id)
  end

  def in_progress
    @in_progress ||= boards.flat_map { |board| board.in_progress.map { |story| Entry.new(story:, board:) } }
  end

  def projects
    scope = space ? Project.active.where(space:) : Project.active
    scope.includes(:space, :pauses).sort_by { |project| [ project.space_id, project.name.downcase ] }
  end
end
