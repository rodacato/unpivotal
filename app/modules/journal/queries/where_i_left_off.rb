module Journal
  module Queries
    # The Started or Finished story with the owner's latest progress, everywhere, in one space or in one project.
    class WhereILeftOff
      Place = Data.define(:story, :at, :note)

      # where narrows the events: project_id or space_id.
      def self.call(**where)
        event = Event.joins(:story).merge(Story.kept.where(state: %w[started finished]))
                     .where(kind: Domain::Progress::KINDS, actor: Domain::Progress::BY, **where)
                     .order(:created_at, :id).last
        Place.new(story: event.story, at: event.created_at, note: event.story.notes.first) if event
      end
    end
  end
end
