module Stories
  module Domain
    # The order of the Icebox and the Backlog of one project: the numbers of their stories, without the archived ones.
    Lists = Data.define(:icebox, :backlog) do
      def initialize(icebox: [], backlog: [])
        super
      end

      def in(list)
        { "icebox" => icebox, "backlog" => backlog }.fetch(list)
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
        with(icebox: icebox - [ story.id ], backlog: backlog - [ story.id ])
      end
    end
  end
end
