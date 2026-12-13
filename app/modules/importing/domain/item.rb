module Importing
  module Domain
    # One thing of the other tool, already in our words. stage says how far it had got, and rank orders the items of one
    # stage: the lowest first.
    Item = Data.define(:title, :description, :type, :stage, :rank) do
      def initialize(title:, description: "", type: "feature", stage: "idea", rank: 0)
        super
      end

      def feature? = type == "feature"
      def chore? = type == "chore"
    end

    # From the closest to done to the farthest.
    Item::STAGES = %w[done delivered finished started ready idea].freeze
  end
end
