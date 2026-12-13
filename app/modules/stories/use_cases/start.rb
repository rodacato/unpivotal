module Stories
  module UseCases
    class Start < UseCase
      def call(id, actor:)
        answer(store.change_story(id, actor:, now: clock.now) { |story| Domain::Rules.start(story) })
      end
    end
  end
end
