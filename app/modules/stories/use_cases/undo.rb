module Stories
  module UseCases
    class Undo < UseCase
      def call(event_id, actor:)
        now = clock.now
        event = store.event(event_id)
        outcome = store.change_story(event.story_id, actor:, now:) do |story, lists|
          last = store.last_event(event.story_id, kinds: [ *Domain::Rules::UNDOABLE, "undone" ])
          Domain::Rules.undo(story, event:, last:, lists:, actor:, today: now.to_date)
        end
        answer(outcome)
      end
    end
  end
end
