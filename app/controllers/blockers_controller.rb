class BlockersController < ApplicationController
  include ReadsBlockers

  def create
    story = Story.find(params[:story_id])
    text = params[:reason].to_s
    read = read_blocker(story.project, text)
    return refuse(read.refusal, words: read.words) if read.refusal

    answer block_with(story.id, read, text), emptied: "block-#{story.id}", words: read.words
  end

  # The blocker ends, but it stays in the history.
  def destroy
    answer Stories::UseCases::Unblock.new.call(params[:id].to_i, actor: Current.actor)
  end
end
