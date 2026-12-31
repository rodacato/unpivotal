# What is searched for can be as private as a story, so it is kept in the session and never in an address.
class SearchesController < ApplicationController
  def create
    session[:search] = Search.clean(params[:text])
    project = Project.find_by(id: params[:project_id])
    redirect_to project ? on_board_of(project) : search_path({ space_id: params[:space_id].presence }.compact), status: :see_other
  end

  def show
    @space = chosen_space
    projects = @space ? @space.projects.active : Project.active
    @search = Search.new(session[:search], within: Story.where(project: projects), aliases_in: projects, reaching: projects)
  end

  private

  # Keeps what is open when the search starts from the board.
  def on_board_of(project)
    searching = session[:search].present?
    return project_path(project, { searching: ("1" if searching) }.compact) unless URI.parse(request.referer.to_s).path == project_path(project)

    searching ? same_view(add: { searching: 1 }) : same_view(drop: [ "searching" ])
  rescue URI::InvalidURIError
    project_path(project)
  end
end
