module Agents
  class Estimate < WritingTool
    description "Gives points to a feature that has none. The owner changes the points of one that already has them."
    takes(required: %i[story points], **STORY, points: { type: "integer", enum: Stories::Domain::Facts::ESTIMATES, description: "How large it is next to the others of its project." })
    only_adds

    private

    def change(story:, points:, **where)
      story = find_story(story, **where)
      outcome(UseCases::Estimate.new.call(story.id, points:, actor:), story:)
    end
  end
end
