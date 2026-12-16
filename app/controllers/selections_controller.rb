# Changes several stories of a project at once, each with its own use case, in the order of the plan (rule 32).
class SelectionsController < ApplicationController
  UseCases = Stories::UseCases

  PLAN = %w[current backlog icebox].freeze
  CHANGES = %w[backlog icebox archive].freeze

  def update
    to = params[:to].to_s
    return refuse(Stories::Domain::Refusal.new(:unknown_list)) unless CHANGES.include?(to)

    chosen = Array(params[:ids]).map(&:to_i).uniq
    stories = selected(chosen)
    results = in_turn(stories, to).map { |story| [ story, change(story, to) ] }
    tell(to, results, gone: chosen.size - stories.size)
    redirect_to same_view(drop: [ "selecting" ]), status: :see_other
  end

  private

  def selected(ids)
    project = Project.find(params[:project_id])
    project.stories.kept.where(id: ids).where.not(state: "accepted").to_a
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

  # gone counts the chosen stories that were archived, accepted or moved away after the page showed them.
  def tell(to, results, gone:)
    events = results.filter_map { |_, result| result.value!.id if result.success? }
    refused = results.select { |_, result| result.failure? }
    unpointed = refused.filter_map { |story, result| story.number if result.failure.reason == :needs_estimate }
    unchanged = gone + refused.size - unpointed.size
    said = [ left(unpointed), (t("selections.unchanged", count: unchanged) if unchanged.positive?) ].compact.join(" ").presence
    return flash[:alert] = said if events.empty? && said

    flash[:changed] = { "to" => to, "events" => events, "left" => said } if events.any?
  end

  def left(numbers)
    t("selections.left", numbers: numbers.map { |number| "##{number}" }.to_sentence, count: numbers.size) if numbers.any?
  end
end
