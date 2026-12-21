module Stories
  module UseCases
    class WriteNote < UseCase
      def call(story_id, body:, actor:, lesson: false, review: nil)
        note = Domain::Texts.note(body, lesson:, review:)
        return answer(note) if note.is_a?(Domain::Refusal)

        answer(store.add_note(story_id, note, actor:, now: clock.now))
      end
    end
  end
end
