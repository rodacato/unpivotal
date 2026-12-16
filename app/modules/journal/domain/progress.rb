module Journal
  module Domain
    # What counts as having moved a story forward. Creating, estimating, ordering and importing do not.
    module Progress
      KINDS = %w[started finished delivered accepted rejected note_added blocked unblocked task_done].freeze

      # An undo takes back the last change of its story. Texts, notes and tasks are corrected instead, and a blocker is
      # added or removed.
      NEVER_UNDONE = %w[
        created edited note_added note_corrected blocked unblocked tasks_added task_done task_reopened task_corrected task_removed
      ].freeze

      module_function

      # The progress that is left in some events, in order, without what was undone later.
      def standing(events)
        taken_back = events.group_by(&:story_id).values.flat_map { |story_events| undone_in(story_events) }
        (events - taken_back).select { |event| KINDS.include?(event.kind) && event.actor.counts? }
      end

      def undone_in(events)
        events.reject { |event| NEVER_UNDONE.include?(event.kind) }
              .each_cons(2).filter_map { |event, following| event if following.kind == "undone" }
      end
      private_class_method :undone_in
    end
  end
end
