module Stories
  module UseCases
    # Puts a story in an epic of its project, or in none when epic_id is nil.
    class ChangeEpic < UseCase
      def call(id, epic_id:, actor:)
        answer(store.change_story(id, actor:, now: clock.now) { |story| Domain::Rules.change_epic(story, epic_id:, epics: store.epics_of(id)) })
      end
    end
  end
end
