class PausesController < ApplicationController
  before_action { @project = Project.find(params[:project_id]) }

  def create
    @project.pauses.create!(paused_on: Date.current) unless @project.paused?
    redirect_to @project, status: :see_other
  end

  def destroy
    @project.pauses.where(resumed_on: nil).update_all(resumed_on: Date.current)
    redirect_to @project, status: :see_other
  end
end
