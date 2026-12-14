module Agents
  class Unblock < WritingTool
    description "Says that a story no longer waits for something."
    takes(required: %i[blocker], blocker: { type: "integer", description: "Number of the blocker, which comes in waits_for." })
    only_adds

    private

    def change(blocker:)
      blocker = Blocker.find_by(id: blocker) || problem("There is no blocker #{blocker}.")
      outcome(UseCases::Unblock.new.call(blocker.id, actor:), story: blocker.story)
    end
  end
end
