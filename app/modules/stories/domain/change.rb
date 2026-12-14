module Stories
  module Domain
    # A rule said yes: the story as it should be now, the event that tells it, and its new place in the
    # list. The place is nil when it stays, :top, :end, or the number of the story it goes after.
    Change = Data.define(:story, :event, :place) do
      def initialize(story:, event:, place: nil)
        super
      end

      # What the history keeps: each fact that changed, before and after, and where the story was in its list
      # when it moved or left it.
      def data(from:, lists:)
        before, after = from.to_h, story.to_h
        changed = after.keys.reject { |fact| before[fact] == after[fact] }
        told = { before: before.slice(*changed), after: after.slice(*changed) }
        return told unless place || story.archived

        after_which = lists.put(story, place).before(story).first if place
        told.merge(place: { before: lists.before(from).first(Change::NEIGHBOURS), after: after_which })
      end
    end

    # An undo returns beside the closest neighbour that is still in the list.
    Change::NEIGHBOURS = 10
  end
end
