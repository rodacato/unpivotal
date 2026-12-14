class EventsController < ApplicationController
  def undo
    answer Stories::UseCases::Undo.new.call(params[:id].to_i, actor: Current.actor)
  end
end
