module Stories
  module UseCases
    # Succeeds with the event, or with nil when the task already said that.
    class CorrectTask < UseCase
      def call(id, body:, was:, actor:)
        answer(store.change_task(id, actor:, now: clock.now) { |task| Domain::Tasks.correct(task, body:, was:) })
      end
    end
  end
end
