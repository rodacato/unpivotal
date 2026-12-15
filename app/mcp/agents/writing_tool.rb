module Agents
  # A tool that changes the board, through the same use cases as the screen. The history keeps which agent did it.
  class WritingTool < Tool
    include Dry::Monads[:result]

    UseCases = Stories::UseCases

    MODEL = { model: { type: "string", description: "The exact model that you are running as, as in its id. Say unknown if you cannot tell. The history keeps it." } }.freeze

    ORDER = {
      order: { type: "string", minLength: 1, maxLength: 500, description: "The words with which the owner asked you for this, copied as they wrote them. The history of the story keeps them. If the owner did not ask, do not do it." }
    }.freeze

    class << self
      def takes(required: [], **properties)
        super(required: [ *required, :model ], **properties, **MODEL)
      end

      # What an agent does only when the owner asks for it.
      def takes_order(required: [], **properties)
        takes(required: [ *required, :order ], **properties, **ORDER)
      end

      def decides
        annotations(read_only_hint: false, destructive_hint: true, idempotent_hint: false, open_world_hint: false)
      end

      def only_adds
        annotations(read_only_hint: false, destructive_hint: false, idempotent_hint: false, open_world_hint: false)
      end
    end

    def answer(model:, order: nil, **arguments)
      @actor = agent.actor(model: (model unless model.strip.casecmp?("unknown")), order:)
      problem("Say in order the words with which the owner asked you for this.") if order && actor.order.nil?

      change(**arguments)
    end

    private

    attr_reader :actor

    # The story as it is after a use case. When the rules refused, it says why, so the agent can correct itself.
    # words fill the sentence of a refusal.
    def outcome(result, story:, words: {})
      case result
      in Success then Card.brief(story.reload, token:)
      in Failure(refusal) then raise Problem.new(refused(refusal, words).merge(now: Card.brief(story.reload, token:)))
      end
    end

    def refused(refusal, words = {})
      { refused: refusal.reason, why: I18n.t("refusals.#{refusal.reason}", **words) }
    end
  end
end
