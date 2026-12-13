module Importing
  module Domain
    # Why something cannot be imported. The reason is a name that the interface turns into a sentence, with its details.
    Refusal = Data.define(:reason, :details) do
      def initialize(reason:, details: {})
        super
      end
    end
  end
end
