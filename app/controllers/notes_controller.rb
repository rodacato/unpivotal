class NotesController < ApplicationController
  include Dry::Monads[:result]

  def create
    answer Stories::UseCases::WriteNote.new.call(params[:story_id], body: params[:body].to_s, lesson: lesson?, actor: Current.actor),
           emptied: "note-of-#{params[:story_id]}"
  end

  def update
    case Stories::UseCases::CorrectNote.new.call(params[:id], body: params[:body].to_s, was: params[:was].to_s, lesson: lesson?, actor: Current.actor)
    in Failure(reason: :changed_elsewhere) => failure then refuse failure.failure, add: { nota: params[:version].to_s }
    in result then answer result, drop: [ "nota" ]
    end
  end

  private

  def lesson? = params[:lesson] == "1"
end
