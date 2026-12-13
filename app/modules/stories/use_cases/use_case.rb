module Stories
  module UseCases
    # What every use case has: where the stories are kept, what time it is, and one way to answer.
    class UseCase
      include Dry::Monads[:result]

      def initialize(store: Adapters::Database.new, clock: Time.zone)
        @store = store
        @clock = clock
      end

      private

      attr_reader :store, :clock

      # Success with what was saved, or Failure with the Refusal.
      def answer(outcome)
        outcome.is_a?(Domain::Refusal) ? Failure(outcome) : Success(outcome)
      end
    end
  end
end
