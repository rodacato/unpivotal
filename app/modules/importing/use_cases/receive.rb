module Importing
  module UseCases
    # Keeps a file that can be understood. Succeeds with its id.
    class Receive < UseCase
      def call(text)
        yield source.read(text)
        Success(files.keep(text))
      end
    end
  end
end
