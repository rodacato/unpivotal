# Changes several stories of a project at once, each with its own use case, in the order of the plan (rule 32).
class SelectionsController < ApplicationController
  UseCases = Stories::UseCases

  PLAN = %w[current backlog icebox].freeze
  CHANGES = %w[backlog icebox archive].freeze

  def update
    to = params[:to].to_s
    return refuse(Stories::Domain::Refusal.new(:unknown_list)) unless CHANGES.include?(to)

    results = in_turn(selected, to).map { |story| [ story, change(story, to) ] }
    left = results.filter_map { |story, result| story.number if result.failure? && result.failure.reason == :needs_estimate }
    tell(to, results.filter_map { |_, result| result.value!.id if result.success? }, left)
    redirect_to same_view(drop: [ "selecting" ]), status: :see_other
  end

  private

  def selected
    project = Project.find(params[:project_id])
    project.stories.kept.where(id: Array(params[:ids])).where.not(state: "accepted").to_a
  end

  # Backlog takes each at its end and the Icebox each on top, so the last on top is the first in the plan.
  def in_turn(stories, to)
    ordered = stories.reject { |story| story.list == to }.sort_by { |story| [ PLAN.index(story.list), story.position, story.id ] }
    to == "icebox" ? ordered.reverse : ordered
  end

  def change(story, to)
    case to
    when "archive" then UseCases::Archive.new.call(story.id, actor: Current.actor)
    else UseCases::Move.new.call(story.id, to:, place: to == "icebox" ? :top : :end, actor: Current.actor)
    end
  end

  def tell(to, events, left)
    said_left = t("selections.left", numbers: left.map { |number| "##{number}" }.to_sentence, count: left.size) if left.any?
    return flash[:alert] = said_left if events.empty? && said_left

    flash[:changed] = { "to" => to, "events" => events, "left" => said_left } if events.any?
  end
end
