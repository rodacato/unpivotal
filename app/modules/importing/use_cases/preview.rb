module Importing
  module UseCases
    # Says what an import would do, and changes nothing.
    class Preview < UseCase
      Answer = Data.define(:plan, :board)

      def call(id)
        board = yield board_of(id)
        Success(Answer.new(plan: Domain::Plan.of(board.items), board:))
      end
    end
  end
end
