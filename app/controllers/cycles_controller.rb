# A view of My work: how long stories take in each stage, over one project, one space or all.
class CyclesController < ApplicationController
  def show
    @space = chosen_space
    project = Project.find(params[:project_id].to_s) if params[:project_id].present?
    @page = CyclePage.new(space: @space, project:, today: Date.current)
  end
end
