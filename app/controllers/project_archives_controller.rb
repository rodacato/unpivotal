# An archived project is out of every list until it is restored. Nothing of it is lost.
class ProjectArchivesController < ApplicationController
  before_action { @project = Project.find(params[:project_id]) }

  def create
    @project.archive
    flash[:said] = t("project_archives.archived", name: @project.name)
    redirect_to root_path, status: :see_other
  end

  def destroy
    @project.restore
    flash[:said] = t("project_archives.restored", name: @project.name)
    redirect_to @project, status: :see_other
  end
end
