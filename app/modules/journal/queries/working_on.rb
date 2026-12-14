module Journal
  module Queries
    # Who took each story as far as it is now, by the number of the story. A step that was undone does not count.
    class WorkingOn
      STEPS = %w[started finished delivered].freeze

      def self.of(story_ids)
        facts = Event.where(story_id: story_ids).order(:id).map { |event| Domain::Fact.of(event) }
        Domain::Progress.standing(facts).select { |fact| STEPS.include?(fact.kind) }.to_h { |fact| [ fact.story_id, fact.actor ] }
      end
    end
  end
end
