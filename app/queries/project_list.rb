# Every project that is not archived, grouped by space, with how it is going in a few words.
class ProjectList
  # Also those that have no project yet.
  def all_spaces
    @all_spaces ||= Space.includes(projects: :pauses).order(:id).to_a
  end

  def spaces
    @spaces ||= all_spaces.select { |space| projects_of(space).any? }
  end

  # Nobody has made a project yet. With all of them archived, the board is not new.
  def unused?
    all_spaces.all? { |space| space.projects.empty? }
  end

  def all_archived?
    spaces.empty? && !unused?
  end

  def projects_of(space)
    space.projects.reject(&:archived?).sort_by { |project| project.name.downcase }
  end

  def in_progress(project)
    in_progress_by_project.fetch(project.id, 0)
  end

  # What its projects say one by one, so a paused one adds nothing.
  def in_progress_in(space)
    projects_of(space).reject(&:paused?).sum { |project| in_progress(project) }
  end

  def empty?(project)
    with_stories.exclude?(project.id)
  end

  private

  def in_progress_by_project
    @in_progress_by_project ||= Story.kept.where(state: %w[started finished delivered]).group(:project_id).count
  end

  def with_stories
    @with_stories ||= Story.kept.distinct.pluck(:project_id)
  end
end
