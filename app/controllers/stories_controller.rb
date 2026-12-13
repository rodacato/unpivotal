class StoriesController < ApplicationController
  include Dry::Monads[:result]

  before_action :set_story, except: :create

  def show
    @project = @story.project
    @board = Board.new(@project, today: Date.current)
    @state = BoardState.from(params)
  end

  def create
    project = Project.find(params[:project_id])
    answer CreateStory.call(
      project, title: params[:title].to_s, type: params[:type].to_s, panel: params[:panel].to_s, points: points,
      description: params[:description].to_s, actor: ACTOR
    )
  end

  # Saves one text while the owner writes. The page stays as it is.
  def update
    result = EditStory.call(@story, field: params[:field].to_s, text: params[:text].to_s, was: params[:was].to_s, actor: ACTOR)
    if result.is_a?(Stories::Domain::Refusal)
      render json: { message: t("refusals.#{result.reason}") }, status: :unprocessable_content
    else
      render json: { text: result[params[:field]] }
    end
  end

  def step
    answer ChangeState.call(@story, step: params[:step], reason: params[:reason].to_s, actor: ACTOR), drop: [ "rechazar" ]
  end

  def accept
    case Stories::UseCases::Accept.new.call(@story.id, actor: ACTOR)
    in Success(event) then answer(event)
    in Failure(refusal) then refuse(refusal)
    end
  end

  def estimate
    answer EstimateStory.call(@story, points:, actor: ACTOR)
  end

  def type
    result = ChangeType.call(@story, type: params[:type].to_s, points:, actor: ACTOR)
    return refuse(result, add: { puntos: @story.id }) if result == Stories::Domain::Refusal.new(:needs_estimate)

    answer result, drop: [ "puntos" ]
  end

  def move
    place = { "top" => :top, "end" => :end }.fetch(params[:place]) { params[:place].to_i }
    result = MoveStory.call(@story, to: params[:list].to_s, place:, points:, actor: ACTOR)
    return redirect_to(same_view, status: :see_other) if result == Stories::Domain::Refusal.new(:already_there)

    answer result
  end

  def archive
    answer ArchiveStory.call(@story, actor: ACTOR)
  end

  def restore
    answer RestoreStory.call(@story, actor: ACTOR)
  end

  private

  def set_story
    @story = Story.find(params[:id])
  end

  def points
    Integer(params[:points], exception: false)
  end
end
