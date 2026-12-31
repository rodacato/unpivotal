module Journal
  module Queries
    # Who took each story as far as it is now, by the number of the story. A step that was undone does not count,
    # nor does the delivery of a story that was rejected: it is again with whoever worked on it. The
    # Finish of an agent on a chore delivers it, so that one tells who worked.
    class WorkingOn
      STEPS = %w[started finished delivered].freeze

      def self.of(story_ids)
        facts = Event.where(story_id: story_ids).order(:id).map { |event| Domain::Fact.of(event) }
        steps = Domain::Progress.standing(facts).select { |fact| [ *STEPS, "rejected" ].include?(fact.kind) }
        steps.group_by(&:story_id).transform_values { |story_steps| last_to_take(story_steps) }.compact
      end

      def self.last_to_take(steps)
        steps = steps.reject { |step| step.kind == "delivered" && !step.finishes } if steps.last.kind == "rejected"
        steps.reverse.find { |step| STEPS.include?(step.kind) }&.actor
      end
      private_class_method :last_to_take
    end
  end
end
