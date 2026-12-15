class BlockersController < ApplicationController
  def create
    story = Story.find(params[:story_id])
    reference = Stories::Domain::Rules.reference(params[:reason].to_s)
    return block_by_sentence(story) unless reference

    project = reference.project ? story.project.space.projects.find_by("lower(name) = lower(?)", reference.project) : story.project
    return refuse(Stories::Domain::Refusal.new(:unknown_project), words: { name: reference.project, names: project_names(story) }) unless project

    named = [ reference.project, "##{reference.number}" ].compact.join(" ")
    blocking = project.stories.find_by(number: reference.number)
    return refuse(Stories::Domain::Refusal.new(:unknown_story), words: { story: named }) unless blocking

    answer Stories::UseCases::BlockBy.new.call(story.id, blocking_id: blocking.id, actor: Current.actor), emptied: "block-#{story.id}", words: { story: named }
  end

  # The blocker ends, but it stays in the history.
  def destroy
    answer Stories::UseCases::Unblock.new.call(params[:id].to_i, actor: Current.actor)
  end

  private

  def block_by_sentence(story)
    answer Stories::UseCases::Block.new.call(story.id, reason: params[:reason].to_s, actor: Current.actor), emptied: "block-#{story.id}"
  end

  def project_names(story)
    story.project.space.projects.order(:name).pluck(:name).join(", ")
  end
end
