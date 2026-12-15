module Stories
  module UseCases
    class DateRelease < UseCase
      def call(id, on:, actor:)
        answer(store.change_story(id, actor:, now: clock.now) { |story| Domain::Rules.date_release(story, on:) })
      end
    end
  end
end
