module Stories
  module UseCases
    # The owner returns a delivered story to Started and says what is missing.
    class Reject < UseCase
      def call(id, reason:, actor:)
        answer(store.change_story(id, actor:, now: clock.now) { |story| Domain::Rules.reject(story, reason:, actor:) })
      end
    end
  end
end
