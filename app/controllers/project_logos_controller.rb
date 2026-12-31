class ProjectLogosController < ApplicationController
  before_action { @project = Project.find(params[:project_id]) }

  def update
    file = params[:logo]
    problem = problem_with(file)
    return refuse(Stories::Domain::Refusal.new(problem)) if problem

    @project.put_logo(file.tap(&:rewind).read.b)
    say t("project_marks.logo_saved")
  end

  def destroy
    @project.remove_logo
    say t("project_marks.logo_removed")
  end

  private

  # The size is read from the file on disk before its bytes enter memory.
  def problem_with(file)
    return :logo_missing unless file.respond_to?(:read)
    return :logo_too_big if file.size > ProjectLogo::LARGEST

    ProjectLogo.problem_with(file.read.b)
  end

  def say(text)
    flash[:said] = text
    redirect_to edit_project_path(@project), status: :see_other
  end
end
