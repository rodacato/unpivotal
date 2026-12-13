module Stories
  module UseCases
    class Archive < UseCase
      def call(id, actor:)
        answer(store.change_story(id, actor:, now: clock.now) { |story| Domain::Rules.archive(story) })
      end
    end
  end
end
