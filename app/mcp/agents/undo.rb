module Agents
  class Undo < WritingTool
    description "Takes back the last change of a story, only when the owner asked for it. Read the story first, to be sure that it is the change they mean. Texts and notes are corrected, not undone, and only the owner undoes a change of type, on the screen."
    takes_order(required: %i[story change], **STORY, change: { type: "integer", description: "Number of the change, which comes in last_change of read_story." })
    decides

    private

    # Somebody else may have changed the story meanwhile. The rules undo only the last change, so another one is refused.
    def change(story:, change:, **where)
      story = find_story(story, **where)
      event = story.events.find_by(id: change) || problem("Story ##{story.number} has no change #{change}.")
      # Undoing it would write in a project that the token may not reach, and only the owner moves between projects.
      problem("Only the owner takes a story back to the project it left, on the screen.") if event.kind == "changed_project"
      outcome(UseCases::Undo.new.call(event.id, actor:), story:)
    end
  end
end
