module Importing
  module UseCases
    # The owner changed their mind: the file goes away.
    class Forget < UseCase
      def call(id)
        files.delete(id)
        Success(id)
      end
    end
  end
end
