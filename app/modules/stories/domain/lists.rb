module Stories
  module Domain
    # The order of the three lists of one project: the numbers of their stories, without the archived ones.
    Lists = Data.define(:icebox, :current, :backlog) do
      def initialize(icebox: [], current: [], backlog: [])
        super
      end

      def in(list)
        to_h.fetch(list.to_sym)
      end

      # The stories before this one, the closest first.
      def before(story)
        ids = self.in(story.list)
        ids.first(ids.index(story.id) || 0).reverse
      end

      # place is :top, :end, or the number of the story to go after.
      def put(story, place)
        others = self.in(story.list) - [ story.id ]
        index = { top: 0, end: others.size }.fetch(place) { (others.index(place) || others.size - 1) + 1 }
        without(story).with(story.list.to_sym => others.insert(index, story.id))
      end

      private

      def without(story)
        with(**to_h.transform_values { |ids| ids - [ story.id ] })
      end
    end
  end
end
