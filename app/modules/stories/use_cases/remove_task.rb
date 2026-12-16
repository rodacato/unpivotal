module Stories
  module UseCases
    # The task leaves the story. Its event keeps its text, so the history can still name it.
    class RemoveTask < UseCase
      def call(id, actor:)
        answer(store.remove_task(id, actor:, now: clock.now))
      end
    end
  end
end
