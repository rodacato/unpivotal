module Agents
  class CheckTask < WritingTool
    description "Marks a task of a story as done, or opens it again. read_story gives each task with its id."
    takes(
      required: %i[story task done],
      **STORY,
      task: { type: "integer", description: "The task value of the task, as read_story gives it. It is an id, not its place in the list." },
      done: { type: "boolean", description: "true when it is done, false to open it again." }
    )
    only_adds

    private

    def change(story:, task:, done:, **where)
      story = find_story(story, **where)
      found = story.tasks.find_by(id: task) || problem("Story ##{story.number} has no task #{task}.")
      outcome(UseCases::CheckTask.new.call(found.id, done:, actor:), story:)
    end
  end
end
