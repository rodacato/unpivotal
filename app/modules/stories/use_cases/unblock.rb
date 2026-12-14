module Stories
  module UseCases
    class Unblock < UseCase
      def call(blocker_id, actor:)
        answer(store.unblock_story(blocker_id, actor:, now: clock.now))
      end
    end
  end
end
