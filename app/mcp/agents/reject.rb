module Agents
  class Reject < Decision
    description "Returns a delivered story to Started for the owner, with what is missing, only when they asked for it."
    runs Stories::UseCases::Reject,
         required: %i[reason], reason: { type: "string", description: "What is missing to accept it, as the owner said it." }
  end
end
