module Stories
  module UseCases
    # Says in a sentence why a story cannot move.
    class Block < UseCase
      def call(id, reason:, actor:)
        answer(store.block_story(id, actor:, now: clock.now) { |story| Domain::Rules.block(story, reason:) })
      end
    end
  end
end
