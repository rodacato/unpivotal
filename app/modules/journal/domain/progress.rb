module Journal
  module Domain
    # What counts as having moved a story forward. Creating, estimating, ordering, labelling and importing do not.
    module Progress
      KINDS = %w[started finished delivered accepted rejected note_added blocked unblocked task_done].freeze

      # An undo takes back the last change of its story. Texts, notes and tasks are corrected instead, and a blocker, a label
      # or an image is added or removed. The link to a pull request and the date of a release are written again.
      NEVER_UNDONE = %w[
        created edited note_added note_corrected blocked unblocked tasks_added task_done task_reopened task_corrected task_removed
        label_added label_removed image_added image_removed pull_request_linked dated
      ].freeze

      module_function

      # The progress that is left in some events, in order, without what was undone or reopened later.
      def standing(events)
        taken_back = events.group_by(&:story_id).values.flat_map { |story_events| undone_in(story_events) } + reopened_in(events)
        (events - taken_back).select { |event| KINDS.include?(event.kind) && event.actor.counts? }
      end

      # A task done and then opened again was not finished. Done once more after that, it counts.
      def reopened_in(events)
        reopened = Set.new
        events.reverse.select do |event|
          reopened.add(event.task_id) if event.kind == "task_reopened"
          event.kind == "task_done" && reopened.delete?(event.task_id)
        end
      end
      private_class_method :reopened_in

      # The events of one story that an undo took back.
      def undone_in(events)
        events.reject { |event| NEVER_UNDONE.include?(event.kind) }
              .each_cons(2).filter_map { |event, following| event if following.kind == "undone" }
      end
    end
  end
end
