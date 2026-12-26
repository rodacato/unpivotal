module Agents
  # Several at once, because a deploy ships several. Accept and Reject stay one by one: each one is a decision.
  class Deliver < WritingTool
    MOST = 50

    description "Leaves finished stories ready for the owner to accept or reject, once they shipped in a deploy. Only when the owner asks. " \
                "Give every story of that deploy in one call. One that cannot be delivered does not stop the others: it comes in not_delivered, with why."
    takes(
      required: %i[stories],
      stories: { type: "array", items: { type: "integer" }, minItems: 1, maxItems: MOST, description: "Numbers of the stories, as in [142, 145]. All have to be of the project that you name." },
      **PROJECT
    )
    only_adds

    private

    # A number that the project does not have may mean another project, so it stops all of them before anything is written.
    def change(stories:, **where)
      project = find_project(**where)
      found = stories.uniq.map { |number| story_numbered(number, project:) }
      not_delivered, delivered = found.map { |story| deliver(story) }.partition { |answer| answer.key?(:refused) }
      raise Problem.new({ not_delivered: }) if delivered.empty?

      { delivered:, not_delivered: not_delivered.presence }.compact
    end

    def deliver(story)
      outcome(UseCases::Deliver.new.call(story.id, actor:), story:)
    rescue Problem => problem
      problem.answer
    end
  end
end
