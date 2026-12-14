module Journal
  module Queries
    # Who wrote each note of some stories, and who corrected it when it was somebody else. The history says it, by the number
    # of the note.
    class NoteAuthors
      Signed = Data.define(:wrote, :corrected)

      def self.of(story_ids)
        told = Event.where(story_id: story_ids, kind: %w[note_added note_corrected]).order(:id).group_by { |event| event.data["note_id"] }
        told.transform_values do |events|
          wrote, last = Actor.of(events.first), Actor.of(events.last)
          Signed.new(wrote:, corrected: (last if last.id != wrote.id))
        end
      end
    end
  end
end
