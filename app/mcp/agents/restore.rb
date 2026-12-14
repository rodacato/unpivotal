module Agents
  class Restore < Decision
    description "Brings an archived story back, only when the owner asked for it."
    runs Stories::UseCases::Restore
  end
end
