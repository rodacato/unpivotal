module Agents
  class Block < WritingTool
    description "Says in one sentence what a story waits for. It cannot start until that ends."
    takes(required: %i[story reason], **STORY, reason: { type: "string", maxLength: 250, description: "What it waits for, and from whom." })
    only_adds

    private

    def change(story:, reason:, **where)
      story = find_story(story, **where)
      outcome(UseCases::Block.new.call(story.id, reason:, actor:), story:)
    end
  end
end
