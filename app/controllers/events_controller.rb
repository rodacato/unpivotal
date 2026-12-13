class EventsController < ApplicationController
  def undo
    answer UndoChange.call(Event.find(params[:id]), actor: ACTOR)
  end
end
