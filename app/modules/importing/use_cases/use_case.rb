module Importing
  module UseCases
    # What the three steps of an import share. yield takes the value out of a Success; a Failure ends the use case there
    # and is its answer.
    class UseCase
      include Dry::Monads[:result, :do]

      def initialize(files: Adapters::TemporaryFiles.new, source: Adapters::GitHubBoard.new, tracker: Adapters::Unpivotal.new)
        @files = files
        @source = source
        @tracker = tracker
      end

      private

      attr_reader :files, :source, :tracker

      def board_of(id)
        text = files.find(id)
        text ? source.read(text) : Failure(Domain::Refusal.new(reason: :file_is_gone))
      end
    end
  end
end
