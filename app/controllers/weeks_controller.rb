# Fills this week with the top of the Backlog, as far as the velocity allows.
class WeeksController < ApplicationController
  def update
    board = Board.new(Project.find(params[:project_id]), today: Date.current)
    done, refused = board.fitting.map { |story| Stories::UseCases::Move.new.call(story.id, to: "current", place: :end, actor: Current.actor) }.partition(&:success?)
    return refuse(refused.first.failure) if done.empty? && refused.any?

    tell done.map { |move| move.value!.id }, unchanged: refused.size
    redirect_to same_view, status: :see_other
  end

  private

  # What the page offered may not fit any more, and then there is nothing to undo.
  def tell(events, unchanged:)
    return flash[:said] = t("layouts.notice.changed.current", count: 0) if events.empty?

    flash[:changed] = { "to" => "current", "events" => events, "left" => (t("selections.unchanged", count: unchanged) if unchanged.positive?) }
  end
end
