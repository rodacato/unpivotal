class NotesController < ApplicationController
  def create
    answer WriteNote.call(Story.find(params[:story_id]), body: params[:body].to_s, actor: ACTOR)
  end

  def update
    note = Note.find(params[:id])
    result = CorrectNote.call(note, body: params[:body].to_s, was: params[:was].to_s, actor: ACTOR)
    return refuse(result, add: { nota: params[:version].to_s }) if result == Stories::Domain::Refusal.new(:changed_elsewhere)

    answer result, drop: [ "nota" ]
  end
end
