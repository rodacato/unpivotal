class NotesController < ApplicationController
  include Dry::Monads[:result]

  def create
    answer Stories::UseCases::WriteNote.new.call(params[:story_id], body: params[:body].to_s, lesson: lesson?, actor: Current.actor),
           emptied: "note-of-#{params[:story_id]}"
  end

  # A mark that was not touched is not sent, because it can have changed in another window.
  def update
    case Stories::UseCases::CorrectNote.new.call(params[:id], body: params[:body].to_s, was: params[:was].to_s, lesson: (lesson? unless lesson? == (params[:was_lesson] == "1")), actor: Current.actor)
    in Failure(reason: :changed_elsewhere) => failure then refuse failure.failure, add: { correcting: params[:version].to_s }
    in result then answer result, drop: [ "correcting" ]
    end
  end

  private

  def lesson? = params[:lesson] == "1"
end
