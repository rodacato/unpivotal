module Journal
  module Domain
    # What each agent and model delivered, what was rejected of it and how much passed at the first try. A delivery
    # belongs to whoever finished the work before it, because the owner delivers what a deploy ships. The Finish of an agent
    # on a chore is its delivery too.
    module Deliveries
      # One agent with one declared model.
      Tally = Data.define(:handle, :name, :model, :delivered, :rejected, :first_time) do
        def initialize(handle:, name:, model:, delivered: 0, rejected: 0, first_time: 0)
          super
        end
      end

      module_function

      # steps are Cycle::Step with an actor, each story's in the order they happened. since leaves out the deliveries
      # before that day, with what followed them.
      def by_agent(steps, since:)
        tallies = {}
        steps.group_by(&:story_id).each_value do |story_steps|
          count_story(Cycle.standing(story_steps), since:) do |actor, field|
            key = [ actor.id, actor.model ]
            tallies[key] ||= Tally.new(handle: actor.id.delete_prefix(Actor::AGENT), name: actor.name, model: actor.model)
            tallies[key] = tallies[key].with(field => tallies[key].public_send(field) + 1)
          end
        end
        tallies.values.sort_by { |tally| [ tally.name.to_s.downcase, tally.model.to_s ] }
      end

      # Yields the actor and the field to add one to, for each delivery of the story and what came of it.
      def count_story(steps, since:)
        finisher = delivered_by = nil
        rejected = false
        steps.each do |step|
          # Back in unstarted, what was delivered is no longer what gets accepted.
          delivered_by = nil if step.unstarted
          case step.kind
          when "finished" then finisher = step.actor
          when "delivered"
            finisher = step.actor if step.finishes
            delivered_by = (finisher if finisher&.agent? && step.on >= since)
            yield delivered_by, :delivered if delivered_by
          when "rejected"
            rejected = true
            yield delivered_by, :rejected if delivered_by
          when "accepted"
            yield delivered_by, :first_time if delivered_by && !rejected
          end
        end
      end

      private_class_method :count_story
    end
  end
end
