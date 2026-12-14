module Journal
  module Queries
    # The Started or Finished story with the owner's latest progress, everywhere or in some projects.
    class WhereILeftOff
      Place = Data.define(:story, :at, :note)

      # where narrows the events, as in project_id: 4 or project_id: [4, 7].
      def self.call(**where)
        event = Event.joins(:story).merge(Story.kept.where(state: %w[started finished]))
                     .where(kind: Domain::Progress::KINDS, actor: Domain::Progress::BY, **where)
                     .order(:created_at, :id).last
        Place.new(story: event.story, at: event.created_at, note: event.story.notes.first) if event
      end
    end
  end
end
