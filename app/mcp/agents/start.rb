module Agents
  class Start < Step
    description "Says that you begin to work on a story. It goes to Current. A feature needs points first."
    runs Stories::UseCases::Start
  end
end
