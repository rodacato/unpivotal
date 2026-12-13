class NotesController < ApplicationController
  def create
    answer WriteNote.call(Story.find(params[:story_id]), body: params[:body].to_s, actor: ACTOR)
  end

  def update
    answer CorrectNote.call(Note.find(params[:id]), body: params[:body].to_s, actor: ACTOR)
  end
end
