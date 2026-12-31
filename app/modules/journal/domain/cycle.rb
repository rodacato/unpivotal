module Journal
  module Domain
    # How long a story spent in each stage, read from its history: started (to its first Delivered), review (Delivered to
    # the owner's decision) and comeback (a reject to the next Delivered). A stage that has not ended has no duration.
    module Cycle
      STAGES = %i[started review comeback].freeze

      # What each kind does to the stages, in order, so a Delivered ends started or comeback before it begins review.
      TRANSITIONS = {
        "started" => { started: :begin },
        "delivered" => { started: :end, comeback: :end, review: :begin },
        "accepted" => { review: :end },
        "rejected" => { review: :end, comeback: :begin }
      }.freeze

      # One event as this rule reads it: at is its time, on the owner's local date, unstarted that the story went back to
      # unstarted with it, which drops every stage that was open, finishes that a delivery came straight from Started, as
      # the Finish of an agent on a chore, and actor who did it.
      Step = Data.define(:story_id, :kind, :at, :on, :unstarted, :finishes, :actor) do
        def initialize(story_id:, kind:, at:, on:, unstarted: false, finishes: false, actor: nil)
          super
        end
      end

      # A stage of one story that ended. Its seconds leave out the time the story was archived.
      Stage = Data.define(:story_id, :name, :seconds, :ended_on)

      # The stages open in one story, and the time it spent archived since each began.
      class Clock
        def initialize
          @began = {}
          @away = {}
          @archived_at = nil
        end

        def begin(name, at)
          @began[name] ||= at
        end

        # The seconds since the stage began, without those archived. nil when it was not open.
        def end(name, at)
          began = @began.delete(name) or return
          at - began - @away.delete(name).to_i
        end

        def archive(at)
          @archived_at ||= at
        end

        def restore(at)
          return unless @archived_at

          @began.each_key { |name| @away[name] = @away.fetch(name, 0) + (at - @archived_at) }
          @archived_at = nil
        end

        def drop_all
          @began.clear
          @away.clear
        end
      end

      module_function

      # The stages that ended, of every story in some steps. Each story's steps come in the order they happened.
      def stages(steps)
        steps.group_by(&:story_id).values.flat_map { |story_steps| stages_of(standing(story_steps)) }
      end

      # How many times each story was rejected, without the rejects that were undone.
      def rejections(steps)
        steps.group_by(&:story_id).transform_values { |story_steps| standing(story_steps).count { |step| step.kind == "rejected" } }
      end

      def median(values)
        return if values.empty?

        sorted = values.sort
        middle = sorted.size / 2
        sorted.size.odd? ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2.0
      end

      # A step that was undone never happened, and neither did its undo.
      def standing(steps)
        steps - Progress.undone_in(steps) - steps.select { |step| step.kind == "undone" }
      end

      def stages_of(steps)
        clock = Clock.new
        steps.each_with_object([]) do |step, ended|
          clock.archive(step.at) if step.kind == "archived"
          clock.restore(step.at) if step.kind == "restored"
          next clock.drop_all if step.unstarted

          TRANSITIONS.fetch(step.kind, {}).each do |name, action|
            next clock.begin(name, step.at) if action == :begin

            seconds = clock.end(name, step.at)
            ended << Stage.new(story_id: step.story_id, name:, seconds:, ended_on: step.on) if seconds
          end
        end
      end

      private_class_method :stages_of
    end
  end
end
