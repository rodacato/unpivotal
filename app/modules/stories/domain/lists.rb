module Stories
  module Domain
    # The order of the three lists of one project: the numbers of their stories, without the archived ones. states holds
    # the state of each story in Current, which is ordered by state first and by the owner within each state.
    Lists = Data.define(:icebox, :current, :backlog, :states) do
      def initialize(icebox: [], current: [], backlog: [], states: {})
        super
      end

      def self.rank(state) = Lists::STATE_ORDER.index(state)

      def in(list)
        to_h.fetch(list.to_sym)
      end

      # The stories before this one, the closest first.
      def before(story)
        ids = self.in(story.list)
        ids.first(ids.index(story.id) || 0).reverse
      end

      # place is :top, :end, or the number of the story to go after. In Current it is the top, the end or that place
      # inside the group of the story's state, so no place takes a story out of it.
      def put(story, place)
        others = self.in(story.list) - [ story.id ]
        index = { top: 0, end: others.size }.fetch(place) { (others.index(place) || others.size - 1) + 1 }
        return without(story).with(story.list.to_sym => others.insert(index, story.id)) unless story.list == "current"

        without(story).with(current: others.insert(inside_group(others, story, index), story.id), states: states.merge(story.id => story.state))
      end

      private

      def inside_group(others, story, index)
        rank = Lists.rank(story.state)
        ranks = others.map { |id| Lists.rank(states.fetch(id, "unstarted")) }
        index.clamp(ranks.count { |other| other < rank }, ranks.count { |other| other <= rank })
      end

      def without(story)
        with(**to_h.except(:states).transform_values { |ids| ids - [ story.id ] })
      end
    end

    # Current goes from what is done to what has not begun, as in Tracker.
    Lists::STATE_ORDER = %w[accepted delivered finished started unstarted].freeze
  end
end
