module Stories
  module UseCases
    # Brings back the title or the description that an edit replaced, named by the event of that edit.
    class RestoreText < UseCase
      def call(event_id, actor:)
        answer(store.restore_text(event_id, actor:, now: clock.now) { |saved, kept| Domain::Texts.restore(saved, kept:) })
      end
    end
  end
end
