module Agents
  class Unblock < WritingTool
    description "Says that a story no longer waits for something."
    takes(required: %i[story blocker], **STORY, blocker: { type: "integer", description: "Number of the blocker, which comes in waits_for." })
    only_adds

    private

    def change(story:, blocker:, **where)
      story = find_story(story, **where)
      blocker = Blocker.find_by(id: blocker, story:) || problem("Story ##{story.number} has no blocker #{blocker}.")
      outcome(UseCases::Unblock.new.call(blocker.id, actor:), story:)
    end
  end
end
