module Stories
  module Domain
    # A rule said yes: the story as it should be now, the event that tells it, and its new place in the
    # list. The place is nil when it stays, :top, :end, or the number of the story it goes after.
    Change = Data.define(:story, :event, :place) do
      def initialize(story:, event:, place: nil)
        super
      end
    end
  end
end
