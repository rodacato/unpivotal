# Fills this week with the top of the Backlog, as far as the velocity allows.
class WeeksController < ApplicationController
  def update
    board = Board.new(Project.find(params[:project_id]), today: Date.current)
    moves = board.fitting.map { |story| Stories::UseCases::Move.new.call(story.id, to: "current", place: :end, actor: Current.actor) }
    refused = moves.find(&:failure?)
    return refuse(refused.failure) if refused

    flash[:said] = t("done.fitted", count: moves.size)
    redirect_to same_view, status: :see_other
  end
end
