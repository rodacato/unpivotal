module Stories
  module UseCases
    class Restore < UseCase
      def call(id, actor:)
        answer(store.change_story(id, actor:, now: clock.now) { |story| Domain::Rules.restore(story) })
      end
    end
  end
end
