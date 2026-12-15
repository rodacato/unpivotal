module Stories
  module UseCases
    # Says that a story waits for another of its space (rule 18).
    class BlockBy < UseCase
      def call(id, blocking_id:, actor:)
        answer(store.block_by_story(id, blocking_id:, actor:, now: clock.now) do |story, waits|
          Domain::Rules.block_by(story, blocking_id:, waits:)
        end)
      end
    end
  end
end
