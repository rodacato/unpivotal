module Importing
  module Ports
    # Keeps a file from the moment it is chosen until it is imported or forgotten.
    module Files
      # Returns the id to ask for it.
      def keep(text) = raise(NotImplementedError)

      # Returns the text, or nil when it is gone.
      def find(id) = raise(NotImplementedError)

      def delete(id) = raise(NotImplementedError)
    end
  end
end
