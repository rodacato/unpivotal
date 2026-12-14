module Stories
  module UseCases
    # Saves the title or the description while the owner writes. Succeeds with the Texts::Edit that was saved.
    class EditText < UseCase
      def call(id, field:, text:, was:, actor:)
        return answer(Domain::Refusal.new(:unknown_field)) unless Domain::Texts::FIELDS.include?(field)

        now = clock.now
        outcome = store.edit_text(id, field:, actor:, now:) do |saved, last_told|
          Domain::Texts.edit(saved, field:, text:, was:, last_told:, actor:, now:)
        end
        answer(outcome)
      end
    end
  end
end
