module Journal
  module Domain
    # What was done in a period. accepted are the numbers of the stories, in order, and progressed says which steps each of
    # the others took. A story accepted in the period is not told twice.
    Summary = Data.define(:accepted, :progressed) do
      # accepted_on holds the day of each accepted story. facts is progress that nobody undid.
      def self.of(period, accepted_on:, facts:)
        accepted = accepted_on.select { |_, day| period.days.cover?(day) }.sort_by { |id, day| [ day, id ] }.map(&:first)
        moved = facts.select { |fact| period.days.cover?(fact.on) && !accepted.include?(fact.story_id) }
        new(accepted:, progressed: moved.group_by(&:story_id).transform_values { |steps| steps.map(&:kind).uniq })
      end

      def empty? = accepted.empty? && progressed.empty?
    end
  end
end
