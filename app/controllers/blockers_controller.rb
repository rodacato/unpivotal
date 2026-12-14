class BlockersController < ApplicationController
  def create
    answer Stories::UseCases::Block.new.call(params[:story_id], reason: params[:reason].to_s, actor: Current.actor),
           emptied: "block-#{params[:story_id]}"
  end

  # The blocker ends, but it stays in the history.
  def destroy
    answer Stories::UseCases::Unblock.new.call(params[:id].to_i, actor: Current.actor)
  end
end
