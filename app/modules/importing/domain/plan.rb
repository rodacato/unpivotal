module Importing
  module Domain
    # Where each item would go. The lists are in order, the first on top.
    Plan = Data.define(:current, :backlog, :icebox, :done) do
      # The plan needs points for a feature, and the other tool has none. Inventing them would spoil the velocity, so a
      # feature waits for them on top of the Icebox, however far it had got.
      def self.of(items)
        done, open = items.partition { |item| item.stage == "done" }
        ordered = open.sort_by.with_index { |item, index| [ Item::STAGES.index(item.stage), item.rank, index ] }
        icebox, backlog = ordered.partition { |item| item.feature? || item.stage == "idea" }
        current, backlog = backlog.partition { |item| steps_to(item).any? }
        new(current:, backlog:, icebox:, done: done.size)
      end

      # The steps that take a story to where it was. Finishing a chore accepts it, and only the owner
      # accepts, so a chore stays started.
      def self.steps_to(item)
        steps = { "started" => %w[start], "finished" => %w[start finish], "delivered" => %w[start finish deliver] }.fetch(item.stage, [])
        item.chore? ? steps.first(1) : steps
      end

      def size = current.size + backlog.size + icebox.size
      def waiting_for_points = icebox.count { |item| item.stage != "idea" }
    end
  end
end
