# Takes a project to another space, whole. Only the owner does it: no tool of the agents leads here.
class ProjectSpacesController < ApplicationController
  NAMED = 5

  def update
    @project = Project.find(params[:project_id])
    space = Space.find(params.expect(:space_id))

    if (problem = move_to(space))
      redirect_to edit_project_path(@project), alert: problem, status: :see_other
    else
      flash[:said] = t("project_spaces.moved", name: @project.name, space: space.name)
      redirect_to @project, status: :see_other
    end
  end

  private

  # Returns why it stays, or nil. The projects of its space are locked as blocking by a story does, so no blocker appears
  # in between. It is locked by its id too, because another move may take it out of that space during the wait.
  def move_to(space)
    Project.transaction do
      Project.where(space_id: @project.space_id).or(Project.where(id: @project.id)).order(:id).lock.load
      next if @project.reload.space_id == space.id

      settled, standing = @project.blockers_with_other_projects.partition(&:settled?)
      next in_the_way(standing) if standing.any?
      next t("project_spaces.name_taken", name: @project.name, space: space.name) unless @project.update(space:)

      settled.each { |blocker| Stories::UseCases::Unblock.new.call(blocker.id, actor: Actor::PROJECT_MOVE) }
      nil
    end
  end

  def in_the_way(blockers)
    named = blockers.first(NAMED).map do |blocker|
      t("project_spaces.waits", story: blocker.story.reference_from(@project.id), blocking: blocker.blocking_story.reference_from(@project.id))
    end
    named << t("project_spaces.more", count: blockers.size - NAMED) if blockers.size > NAMED
    t("project_spaces.blocked", list: named.to_sentence)
  end
end
