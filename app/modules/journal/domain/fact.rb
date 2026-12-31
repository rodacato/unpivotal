module Journal
  module Domain
    # An event as the journal reads it. actor is who did it, and on is the owner's local date. task_id is the task that it
    # tells, if it tells one. finishes is that a delivery is also who did the work saying that it is done.
    Fact = Data.define(:story_id, :kind, :actor, :on, :id, :task_id, :finishes) do
      def initialize(story_id:, kind:, actor:, on:, id:, task_id: nil, finishes: false)
        super
      end

      def self.of(event)
        new(id: event.id, story_id: event.story_id, kind: event.kind, actor: Actor.of(event), on: event.created_at.to_date, task_id: event.data["task_id"],
            finishes: finishes?(event))
      end

      # A delivery that came straight from Started, as the Finish of an agent on a chore.
      def self.finishes?(event) = event.kind == "delivered" && event.data.dig("before", "state") == "started"
    end
  end
end
