module Stories
  module UseCases
    # A chore has nothing to deliver, so this also accepts it.
    class Finish < UseCase
      def call(id, actor:)
        now = clock.now
        answer(store.change_story(id, actor:, now:) { |story| Domain::Rules.finish(story, actor:, today: now.to_date) })
      end
    end
  end
end
