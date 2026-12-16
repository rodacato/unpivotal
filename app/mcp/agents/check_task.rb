module Agents
  class CheckTask < WritingTool
    description "Marks a task of a story as done, or opens it again. read_story lists the tasks in order."
    takes(
      required: %i[story task done],
      **STORY,
      task: { type: "integer", minimum: 1, description: "Place of the task in the story, as read_story gives it: 1 for the first." },
      done: { type: "boolean", description: "true when it is done, false to open it again." }
    )
    only_adds

    private

    def change(story:, task:, done:, **where)
      story = find_story(story, **where)
      found = story.tasks.offset(task - 1).first || problem("Story ##{story.number} has no task #{task}.")
      outcome(UseCases::CheckTask.new.call(found.id, done:, actor:), story:)
    end
  end
end
