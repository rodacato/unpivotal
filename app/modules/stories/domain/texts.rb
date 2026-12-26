module Stories
  module Domain
    # What can happen to a title, a description or a note. was is the text that the writer had in front when they began.
    module Texts
      FIELDS = %w[title description].freeze
      ONE_EVENT_EVERY = 30 * 60
      # A mistaken agent, or a leaked token, would otherwise fill a story. A text saved before stays as it was.
      LONGEST = { "title" => 250, "description" => 20_000, "note" => 20_000 }.freeze

      # The text as it should be now, and whether the history has to tell it. kept is the text that it replaced, when it has
      # to be possible to bring it back.
      Edit = Data.define(:text, :told, :kept) do
        def initialize(text:, told:, kept: nil)
          super
        end
      end
      # A note as it should be now. review is what a reviewer concluded, when the note is a review.
      Entry = Data.define(:text, :lesson, :told, :review) do
        def initialize(text:, lesson:, told:, review: nil)
          super
        end
      end
      REVIEWS = %w[passes fails incomplete].freeze

      module_function

      # Counts every kind of space, also the ones that strip leaves in place.
      def blank?(text)
        !text.match?(/[^[:space:]]/)
      end

      def plain(text)
        text.encode(universal_newline: true)
      end

      def too_long?(text, field)
        text.length > LONGEST.fetch(field)
      end

      def one_line(text)
        text.gsub(/[[:space:]]+/, " ").strip
      end

      # last_told is the event that last told an edit of this field, or nil.
      def edit(saved, field:, text:, was:, last_told:, actor:, now:)
        text = field == "title" ? one_line(text) : plain(text)
        return Refusal.new(:title_missing) if field == "title" && blank?(text)
        return Edit.new(text:, told: false) if text == saved
        return Refusal.new(:"#{field}_too_long") if too_long?(text, field)
        return Refusal.new(:changed_elsewhere) if plain(saved) != plain(was)

        told = !same_edit?(last_told, actor:, now:)
        Edit.new(text:, told:, kept: (saved if told && actor.agent? && !blank?(saved)))
      end

      # Brings back a text that was kept. What it replaces is kept too, whoever wrote it, so this can also be taken back.
      def restore(saved, kept:)
        return Refusal.new(:already_so) if saved == kept

        Edit.new(text: kept, told: true, kept: (saved unless blank?(saved)))
      end

      # The saves of one author in a short time are one edit. An agent that changes its model is another author.
      def same_edit?(last_told, actor:, now:)
        !last_told.nil? && last_told.created_at >= now - ONE_EVENT_EVERY && Actor.of(last_told) == actor
      end
      private_class_method :same_edit?

      # A lesson is a note that its project keeps at hand.
      def note(body, lesson: false, review: nil)
        return Refusal.new(:note_missing) if blank?(body)
        return Refusal.new(:unknown_review) unless review.nil? || REVIEWS.include?(review)

        text = plain(body).strip
        return Refusal.new(:note_too_long) if too_long?(text, "note")

        Entry.new(text:, lesson:, told: true, review:)
      end

      # marked says whether the saved note is a lesson, and a correction that does not say leaves it so.
      # The text that is already saved is not measured again, so a note saved longer than the limit can still be marked.
      def correct_note(saved, marked, body:, was:, lesson: nil)
        lesson = marked if lesson.nil?
        return Entry.new(text: saved, lesson:, told: lesson != marked) if !blank?(body) && plain(body).strip == saved

        corrected = note(body, lesson:)
        return corrected if corrected.is_a?(Refusal)
        return Refusal.new(:changed_elsewhere) if saved != plain(was)

        corrected
      end
    end
  end
end
