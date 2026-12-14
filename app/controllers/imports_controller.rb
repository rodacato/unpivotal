# Brings a board of another tool in three steps: choose the file, see what would enter, import it.
class ImportsController < ApplicationController
  include Dry::Monads[:result]

  BIGGEST_FILE = 10.megabytes

  def new
  end

  def create
    file = params[:file]
    return start_again(t("imports.refusals.no_file")) unless file.respond_to?(:read)
    return start_again(t("imports.refusals.too_big")) if file.size > BIGGEST_FILE

    case Importing::UseCases::Receive.new.call(file.read)
    in Success(id) then redirect_to import_path(id), status: :see_other
    in Failure(refusal) then start_again(explain(refusal))
    end
  end

  def show
    @written = { name: "", space: "", starting_velocity: nil }
    preview
  end

  def update
    @written = { name: params[:name].to_s, space: params[:space].to_s, starting_velocity: Integer(params[:starting_velocity], exception: false) }

    case Importing::UseCases::Import.new.call(params[:id], project: @written)
    in Success(project_id)
      flash[:said] = t("imports.done", count: Story.where(project_id:).count)
      redirect_to project_path(project_id), status: :see_other
    in Failure(refusal)
      @problems = refusal.details[:problems] || [ explain(refusal) ]
      preview status: :unprocessable_content
    end
  end

  def destroy
    Importing::UseCases::Forget.new.call(params[:id])
    redirect_to root_path, status: :see_other
  end

  private

  def preview(status: :ok)
    case Importing::UseCases::Preview.new.call(params[:id])
    in Success(answer)
      @plan, @board = answer.plan, answer.board
      render :show, status:
    in Failure(refusal)
      flash[:alert] = explain(refusal)
      redirect_to new_import_path, status: :see_other
    end
  end

  def start_again(problem)
    @problems = [ problem ]
    render :new, status: :unprocessable_content
  end

  def explain(refusal)
    details = refusal.details
    details = details.merge(why: t("refusals.#{details[:why]}")) if details[:why]
    t("imports.refusals.#{refusal.reason}", **details)
  end
end
