module Stories
  module UseCases
    class Deliver < UseCase
      def call(id, actor:)
        answer(store.change_story(id, actor:, now: clock.now) { |story| Domain::Rules.deliver(story) })
      end
    end
  end
end
