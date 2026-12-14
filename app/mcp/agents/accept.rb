module Agents
  class Accept < Decision
    description "Accepts a delivered story for the owner, only when they asked for it. Never because the work looks good to you."
    runs Stories::UseCases::Accept
  end
end
