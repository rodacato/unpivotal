module Stories
  module UseCases
    class Estimate < UseCase
      def call(id, points:, actor:)
        answer(store.change_story(id, actor:, now: clock.now) { |story| Domain::Rules.estimate(story, points:, actor:) })
      end
    end
  end
end
