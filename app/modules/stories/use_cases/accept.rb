# The owner says that a delivered story is done.
class Stories::UseCases::Accept
  include Dry::Monads[:result]

  def initialize(store: Stories::Adapters::Database.new, clock: Time.zone)
    @store = store
    @clock = clock
  end

  def call(id, actor:)
    now = @clock.now
    outcome = @store.change_story(id, actor:, now:) { |story| Stories::Domain::Rules.accept(story, actor:, today: now.to_date) }

    outcome.is_a?(Stories::Domain::Refusal) ? Failure(outcome) : Success(outcome)
  end
end
