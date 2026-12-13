module Stories
  module UseCases
    class ChangeType < UseCase
      def call(id, type:, actor:, points: nil)
        answer(store.change_story(id, actor:, now: clock.now) { |story| Domain::Rules.change_type(story, type:, points:) })
      end
    end
  end
end
