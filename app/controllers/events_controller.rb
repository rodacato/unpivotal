class EventsController < ApplicationController
  def undo
    answer Stories::UseCases::Undo.new.call(params[:id].to_i, actor: Current.actor)
  end

  # Brings back the text that the edit of this event replaced.
  def restore_text
    answer Stories::UseCases::RestoreText.new.call(params[:id].to_i, actor: Current.actor)
  end

  # Takes back what one selection changed, the last change first, so each story finds its old neighbours in place.
  def undo_all
    events = Event.where(id: Array(params[:ids])).order(id: :desc).pluck(:id)
    undone = events.count { |id| Stories::UseCases::Undo.new.call(id, actor: Current.actor).success? }
    flash[:said] = undone == events.size ? t(".undone", count: undone) : t(".some_undone", count: undone, of: events.size)
    redirect_to same_view, status: :see_other
  end
end
