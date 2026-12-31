module Stories
  module UseCases
    class Undo < UseCase
      def call(event_id, actor:)
        now = clock.now
        event = store.event(event_id)
        rule = lambda do |story, lists, from = nil, to = nil|
          last = store.last_event(event.story_id, kinds: [ *Domain::Rules::UNDOABLE, "undone" ])
          Domain::Rules.undo(story, event:, last:, lists:, actor:, today: now.to_date, from:, to:)
        end
        answer(changing(event, actor:, now:, &rule))
      end

      private

      # A story that changed project goes back to the project it left.
      def changing(event, actor:, now:, &rule)
        return store.change_story(event.story_id, actor:, now:, &rule) unless event.kind == "changed_project"

        store.change_project(event.story_id, project_id: event.data.dig("project", "before"), back_to: event.data.dig("number", "before"), actor:, now:, &rule)
      end
    end
  end
end
