module Journal
  module Queries
    # The Started or Finished story with the latest progress, everywhere or in some projects.
    class WhereILeftOff
      Place = Data.define(:story, :at, :note, :by)

      # where narrows the stories and their events, as in project_id: 4 or project_id: [4, 7]. A story that moved keeps
      # its events in the project it left, so both are narrowed.
      def self.call(**where)
        in_progress = Story.kept.where(state: %w[started finished], **where)
        facts = Event.where(story: in_progress, **where).order(:created_at, :id).map { |event| Domain::Fact.of(event) }
        latest = Domain::Progress.standing(facts).last or return

        event = Event.find(latest.id)
        Place.new(story: event.story, at: event.created_at, note: event.story.notes.first, by: latest.actor)
      end
    end
  end
end
