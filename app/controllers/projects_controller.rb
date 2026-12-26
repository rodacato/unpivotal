class ProjectsController < ApplicationController
  before_action :set_project, only: %i[show edit update]
  before_action :leave_the_session_alone, only: :show, if: -> { request.headers["X-Auto-Refresh"] }

  def show
    session[:project_id] = @project.id
    @board = Board.new(@project, today: Date.current)
    @state = BoardState.from(params)
    @selectable = true
    @search = Search.new(session[:search], within: @project.stories, aliases_in: Project.where(id: @project.id)) if @state.searching
  end

  def new
    @project = Project.new(space_id: params[:space_id])
  end

  def create
    if create_with_its_space
      redirect_to @project
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    written = params.expect(project: %i[name starting_velocity language confidential repository_lines repositories_shown])
    if written.key?(:repository_lines)
      @project.write_repositories(written[:repository_lines], shown: written[:repositories_shown].to_s)
    end

    if @project.update(written.slice(:name, :starting_velocity, :language, :confidential))
      redirect_to @project, status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  # A window that refreshes on its own is not where the owner is, and it must not take the notice of an action that is
  # being answered at the same time. It says which search it shows, because another window may have searched since.
  def leave_the_session_alone
    request.session_options[:skip] = true
    session[:search] = Search.clean(CGI.unescapeURIComponent(request.headers["X-Search"].to_s))
  end

  def set_project
    @project = Project.find(params[:id])
  end

  def project_params
    params.expect(project: %i[name starting_velocity])
  end

  # A project that is refused takes back the space that was created for it.
  def create_with_its_space
    Project.transaction do
      @project = Project.new(project_params.merge(space: chosen_space, began_on: Date.current))
      saved = @project.space&.errors.blank? && @project.save
      saved || raise(ActiveRecord::Rollback)
    end
  end

  # A new name wins over the list.
  def chosen_space
    name = params.dig(:project, :new_space).to_s.squish
    return Space.find_by(id: params.dig(:project, :space_id)) if name.empty?

    Space.named(name)
  end
end
