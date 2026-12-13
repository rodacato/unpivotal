module Importing
  module Domain
    # What a source read. unknown has the names of the states that it did not recognise; their items are ideas.
    Board = Data.define(:items, :pull_requests, :unknown) do
      def initialize(items:, pull_requests: 0, unknown: [])
        super
      end
    end
  end
end
