module Stories
  module UseCases
    # The owner says that a delivered story is done.
    class Accept < UseCase
      def call(id, actor:)
        now = clock.now
        answer(store.change_story(id, actor:, now:) { |story| Domain::Rules.accept(story, actor:, today: now.to_date) })
      end
    end
  end
end
