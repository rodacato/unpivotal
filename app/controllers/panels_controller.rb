class PanelsController < ApplicationController
  def update
    project = Project.find(params[:project_id])
    panel = params[:id].presence_in(Project::PANELS) or return head(:not_found)
    open = params[:open] == "true" ? project.open_panels | [ panel ] : project.open_panels - [ panel ]

    project.update!(open_panels: Project::PANELS & open)
    redirect_to view_after(project, panel), status: :see_other
  end

  private

  def view_after(project, panel)
    return project_path(project) if params[:go] == "true"

    # A form left open in a closed panel would bring it back.
    adding_there = request.referer.to_s.include?("agregar=#{panel}")
    same_view(drop: params[:open] != "true" && adding_there ? [ "agregar" ] : [])
  end
end
