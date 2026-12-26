module Agents
  class AddNote < WritingTool
    # Every session of the project reads all its lessons before it starts.
    LONGEST_LESSON = 400

    description "Writes a note in a story: a decision, something found, a change of course, or what changed and how you checked it. " \
                "Not one for each step. Mark it as a lesson only if it keeps a mistake from happening again in this project."
    takes(
      required: %i[story text],
      **STORY,
      text: { type: "string", description: "Short and complete, for somebody who was not here, in the language of the preferences of the project." },
      lesson: { type: "boolean", description: "Whoever works in this project later reads it before starting. Only what they have to know, in a note of its own of up to #{LONGEST_LESSON} characters, without the report of the work. The rules of the code belong in its repository instead." },
      result: { type: "string", enum: Stories::Domain::Texts::REVIEWS,
                description: "Only for an agent that reviews, in the note of its review: what it concluded. passes when everything holds, fails when " \
                             "something fails, incomplete when nothing fails but something could not be checked. The owner sees it beside the story." }
    )
    only_adds

    private

    def change(story:, text:, lesson: false, result: nil, **where)
      # Every agent reads the lessons before it works, so one that only leaves notes does not write them.
      problem("Your token cannot mark a lesson. Leave it as a note, and the owner marks it.") if lesson && !token.works?
      problem("A lesson has up to #{LONGEST_LESSON} characters, and this one has #{text.strip.size}. Leave in it only what the next one has to know, and the report of the work in another note without the mark.") if lesson && text.strip.size > LONGEST_LESSON
      # The result reads as a review of the work, so the agent that did the work cannot give it to itself.
      problem("Only an agent that reviews gives a result. Leave the note without it.") if result && agent.role != "review"

      story = find_story(story, **where)
      outcome(UseCases::WriteNote.new.call(story.id, body: text, lesson:, review: result, actor:), story:)
    end
  end
end
