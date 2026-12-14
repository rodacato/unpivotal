module Journal
  module Domain
    # An event as the journal reads it. actor is who did it, and on is the owner's local date.
    Fact = Data.define(:story_id, :kind, :actor, :on, :id) do
      def self.of(event)
        new(id: event.id, story_id: event.story_id, kind: event.kind, actor: Actor.of(event), on: event.created_at.to_date)
      end
    end
  end
end
