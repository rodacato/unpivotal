module Agents
  class AddNote < WritingTool
    description "Writes a note in a story: a decision, something found, a change of course, or what changed and how you checked it. " \
                "Not one for each step. Mark it as a lesson only if it keeps a mistake from happening again in this project."
    takes(
      required: %i[story text],
      **STORY,
      text: { type: "string", description: "Short and complete, for somebody who was not here, in the language of the board." },
      lesson: { type: "boolean", description: "Whoever works in this project later reads it before starting. The rules of the code belong in its repository instead." }
    )
    only_adds

    private

    def change(story:, text:, lesson: false, **where)
      story = find_story(story, **where)
      outcome(UseCases::WriteNote.new.call(story.id, body: text, lesson:, actor:), story:)
    end
  end
end
