module Journal
  module Domain
    # What was done in a period, and what was still blocked at its end. accepted are the numbers of the stories, in order.
    # progressed says which steps each of the others took. blocked says since when. A story accepted in the period is not
    # told twice, nor is one that only began to be blocked. agents are those that worked on each story, accepted or not.
    Summary = Data.define(:period, :accepted, :progressed, :blocked, :agents) do
      # accepted_on holds the day of each accepted story. facts is progress that nobody undid.
      def self.of(period, accepted_on:, facts:, blockers: [])
        accepted = accepted_on.select { |_, day| period.days.cover?(day) }.sort_by { |id, day| [ day, id ] }.map(&:first)
        own = facts.select { |fact| period.days.cover?(fact.on) }
        moved = own.reject { |fact| accepted.include?(fact.story_id) }
        steps = moved.group_by(&:story_id).transform_values { |story_facts| story_facts.map(&:kind).uniq }
        blocked = blockers.select { |blocker| blocker.at?(period.ends_on) }.group_by(&:story_id).transform_values { |own| own.map(&:from).min }
        only_blocked = ->(id, kinds) { kinds == %w[blocked] && blocked.key?(id) && period.days.cover?(blocked[id]) }
        new(period:, accepted:, progressed: steps.reject(&only_blocked), blocked:, agents: agents_in(own))
      end

      # The same agent with another model is still the same one.
      def self.agents_in(facts)
        facts.select { |fact| fact.actor.agent? }.group_by(&:story_id)
             .transform_values { |story_facts| story_facts.map { |fact| fact.actor.with(model: nil) }.uniq }
      end
      private_class_method :agents_in

      def newly_blocked = blocked.select { |_, from| period.days.cover?(from) }.keys
      def empty? = accepted.empty? && progressed.empty? && newly_blocked.empty?
    end
  end
end
