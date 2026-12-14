module Agents
  class Deliver < Step
    description "Leaves a finished story ready for the owner to accept or reject. First write a note with what changed and how you checked it."
    runs Stories::UseCases::Deliver
  end
end
