module Journal
  module Domain
    # An event as the journal reads it. actor is who did it, and on is the owner's local date. task_id is the task that it
    # tells, if it tells one.
    Fact = Data.define(:story_id, :kind, :actor, :on, :id, :task_id) do
      def initialize(story_id:, kind:, actor:, on:, id:, task_id: nil)
        super
      end

      def self.of(event)
        new(id: event.id, story_id: event.story_id, kind: event.kind, actor: Actor.of(event), on: event.created_at.to_date, task_id: event.data["task_id"])
      end
    end
  end
end
