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
    return project_path(project, opened: panel) if params[:go] == "true"

    # A search takes the place of the third panel, so opening one closes the search.
    return same_view(add: { opened: panel }, drop: project.open_panels.size > 2 ? [ "searching" ] : []) if params[:open] == "true"

    # A form left open in a closed panel would bring it back.
    adding_there = request.referer.to_s.include?("adding=#{panel}")
    same_view(drop: [ "opened", *("adding" if adding_there) ])
  end
end
