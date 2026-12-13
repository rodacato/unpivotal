# Every project, grouped by space, with how it is going in a few words.
class ProjectList
  def spaces
    @spaces ||= Space.includes(projects: :pauses).order(:id).select { |space| space.projects.any? }
  end

  def projects_of(space)
    space.projects.sort_by { |project| project.name.downcase }
  end

  def in_progress(project)
    in_progress_by_project.fetch(project.id, 0)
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
