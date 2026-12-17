# Changes several stories of a project at once, each with its own use case, in the order of the plan (rule 32).
class SelectionsController < ApplicationController
  UseCases = Stories::UseCases
  Refusal = Stories::Domain::Refusal

  PLAN = %w[current backlog icebox].freeze
  LISTS = %w[backlog icebox].freeze
  CHANGES = [ *LISTS, "archive", "label", "project", "epic" ].freeze

  # to names the change; a move to another project also names it, as project:<id>, and an epic as epic:<id> or epic:none.
  def update
    to, destination_id = params[:to].to_s.split(":", 2)
    return refuse(Refusal.new(:unknown_list)) unless CHANGES.include?(to)
    return refuse(Refusal.new(:project_gone)) if to == "project" && !(@destination = destination(destination_id))
    return refuse(Refusal.new(:epic_gone)) if to == "epic" && destination_id != "none" && !(@epic = project.epics.find_by(id: destination_id))
    return refuse(label_name) if to == "label" && label_name.is_a?(Refusal)

    chosen = Array(params[:ids]).map(&:to_i).uniq
    stories = selected(chosen)
    results = in_turn(stories, to).map { |story| [ story, change(story, to) ] }
    tell(to, results, gone: chosen.size - stories.size)
    redirect_to same_view(drop: [ "selecting" ]), status: :see_other
  end

  private

  def project
    @project ||= Project.find(params[:project_id])
  end

  def destination(id)
    project.space.projects.where.not(id: project.id).find_by(id:)
  end

  def label_name
    @label_name ||= Stories::Domain::Labels.name(params[:label].to_s)
  end

  def selected(ids)
    project.stories.kept.where(id: ids).where.not(state: "accepted").to_a
  end

  # Each lands at the end of the Backlog, or on top of an Icebox, so those on top go last to keep the order of the plan.
  def in_turn(stories, to)
    ordered = stories.reject { |story| story.list == to || (to == "epic" && story.epic_id == @epic&.id) }.sort_by { |story| [ PLAN.index(story.list), story.position, story.id ] }
    %w[icebox project].include?(to) ? ordered.reverse : ordered
  end

  def change(story, to)
    case to
    when "archive" then UseCases::Archive.new.call(story.id, actor: Current.actor)
    when "label" then UseCases::AddLabel.new.call(story.id, text: label_name, actor: Current.actor)
    when "project" then UseCases::ChangeProject.new.call(story.id, project_id: @destination.id, actor: Current.actor)
    when "epic" then UseCases::ChangeEpic.new.call(story.id, epic_id: @epic&.id, actor: Current.actor)
    else UseCases::Move.new.call(story.id, to:, place: to == "icebox" ? :top : :end, actor: Current.actor)
    end
  end

  # gone counts the chosen stories that were archived, accepted or moved away after the page showed them.
  def tell(to, results, gone:)
    done = results.select { |_, result| result.success? }
    refused = results.select { |_, result| result.failure? }
    unpointed = refused.filter_map { |story, result| story.number if result.failure.reason == :needs_estimate }
    unchanged = gone + refused.size - unpointed.size
    said = [ left(unpointed), (t("selections.unchanged", count: unchanged) if unchanged.positive?) ].compact.join(" ").presence
    return flash[:alert] = said if done.empty? && said
    return if done.empty?

    # A label is not undone, as with one story: it is taken off where it shows.
    return flash[:said] = [ t("selections.labelled", count: done.size, label: label_name), said ].compact.join(" ") if to == "label"

    flash[:changed] = { "to" => (to == "epic" && @epic.nil? ? "no_epic" : to), "events" => done.map { |_, result| result.value!.id }, "left" => said,
                        "project" => @destination&.name, "epic" => @epic&.name }
  end

  def left(numbers)
    t("selections.left", numbers: numbers.map { |number| "##{number}" }.to_sentence, count: numbers.size) if numbers.any?
  end
end
