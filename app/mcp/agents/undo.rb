module Agents
  class Undo < WritingTool
    description "Takes back the last change of a story, only when the owner asked for it. Texts and notes are corrected, not undone."
    takes_order(required: %i[story], **STORY)
    decides

    private

    def change(story:, **where)
      story = find_story(story, **where)
      last = story.events.where(kind: Stories::Domain::Rules::UNDOABLE).last || problem("Nothing in story ##{story.id} can be undone.")
      outcome(UseCases::Undo.new.call(last.id, actor:), story:)
    end
  end
end
