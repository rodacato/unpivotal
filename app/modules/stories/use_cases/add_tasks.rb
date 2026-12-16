module Stories
  module UseCases
    # Adds one task for each line of a text, after the tasks that the story has.
    class AddTasks < UseCase
      def call(story_id, text:, actor:)
        tasks = Domain::Tasks.lines(text)
        return answer(tasks) if tasks.is_a?(Domain::Refusal)

        answer(store.add_tasks(story_id, tasks, actor:, now: clock.now))
      end
    end
  end
end
