module Agents
  class AddTasks < WritingTool
    description "Adds tasks to a story, one for each line of the text, after the tasks that it has. " \
                "A list marker such as - or 1. is left out, and a line that starts with [x] is a task already done."
    takes(
      required: %i[story text],
      **STORY,
      text: { type: "string", description: "One task per line, at most 50 lines of 250 characters each, in the language of the preferences of the project." }
    )
    only_adds

    private

    def change(story:, text:, **where)
      story = find_story(story, **where)
      outcome(UseCases::AddTasks.new.call(story.id, text:, actor:), story:)
    end
  end
end
