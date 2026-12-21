module Agents
  class Deliver < Step
    description "Leaves a finished story ready for the owner to accept or reject, once it shipped in a deploy. Only when the owner asks."
    runs Stories::UseCases::Deliver
  end
end
