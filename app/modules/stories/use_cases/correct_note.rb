module Stories
  module UseCases
    # Succeeds with the event, or with nil when the note already said that.
    class CorrectNote < UseCase
      def call(id, body:, was:, actor:, lesson: nil)
        answer(store.change_note(id, actor:, now: clock.now) { |*saved| Domain::Texts.correct_note(*saved, body:, was:, lesson:) })
      end
    end
  end
end
