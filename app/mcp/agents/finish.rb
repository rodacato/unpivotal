module Agents
  class Finish < Step
    description "Says that the work of a started story is done. A chore has no review, so this also accepts it."
    runs Stories::UseCases::Finish
  end
end
