module Agents
  class Finish < Step
    description "Says that the work of a started story is done. A chore has no review, so this also accepts it. " \
                "It is refused while a task of the story is open: check it, or leave a note of what is left for the owner."
    runs Stories::UseCases::Finish
  end
end
