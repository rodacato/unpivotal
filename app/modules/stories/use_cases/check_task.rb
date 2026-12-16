module Stories
  module UseCases
    # Marks a task as done, or opens it again. Succeeds with the event, or with nil when it already was so.
    class CheckTask < UseCase
      def call(id, done:, actor:)
        answer(store.change_task(id, actor:, now: clock.now) { |task| Domain::Tasks.check(task, done:) })
      end
    end
  end
end
