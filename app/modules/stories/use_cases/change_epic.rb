module Stories
  module UseCases
    # Puts a story in an epic of its project, or in none when epic_id is nil. With leaving, only if it is still in that one.
    class ChangeEpic < UseCase
      def call(id, epic_id:, actor:, leaving: nil)
        answer(store.change_story(id, actor:, now: clock.now) do |story|
          Domain::Rules.change_epic(story, epic_id:, epics: store.epics_of(id), actor:, leaving:)
        end)
      end
    end
  end
end
