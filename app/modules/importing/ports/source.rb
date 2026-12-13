module Importing
  module Ports
    # Understands the export of one tool.
    module Source
      # Returns Success with a Board, or Failure with a Refusal that says what is wrong with the text.
      def read(text) = raise(NotImplementedError)
    end
  end
end
