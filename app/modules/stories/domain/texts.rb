module Stories
  module Domain
    # What can happen to a title, a description or a note. was is the text that the writer had in front when they began.
    module Texts
      FIELDS = %w[title description].freeze
      ONE_EVENT_EVERY = 30 * 60

      # The text as it should be now, and whether the history has to tell it.
      Edit = Data.define(:text, :told)

      module_function

      # Counts every kind of space, also the ones that strip leaves in place.
      def blank?(text)
        !text.match?(/[^[:space:]]/)
      end

      def plain(text)
        text.encode(universal_newline: true)
      end

      def one_line(text)
        text.gsub(/[[:space:]]+/, " ").strip
      end

      # last_told is the event that last told an edit of this field, or nil.
      def edit(saved, field:, text:, was:, last_told:, actor:, now:)
        text = field == "title" ? one_line(text) : plain(text)
        return Refusal.new(:title_missing) if field == "title" && blank?(text)
        return Edit.new(text:, told: false) if text == saved
        return Refusal.new(:changed_elsewhere) if plain(saved) != plain(was)

        Edit.new(text:, told: !same_edit?(last_told, actor:, now:))
      end

      # The saves of one author in a short time are one edit. An agent that changes its model is another author.
      def same_edit?(last_told, actor:, now:)
        !last_told.nil? && last_told.created_at >= now - ONE_EVENT_EVERY && Actor.of(last_told) == actor
      end
      private_class_method :same_edit?

      def note(body)
        return Refusal.new(:note_missing) if blank?(body)

        Edit.new(text: plain(body).strip, told: true)
      end

      def correct_note(saved, body:, was:)
        corrected = note(body)
        return corrected if corrected.is_a?(Refusal)
        return corrected.with(told: false) if corrected.text == saved
        return Refusal.new(:changed_elsewhere) if saved != plain(was)

        corrected
      end
    end
  end
end
