module Agents
  class Archive < Decision
    description "Takes a story out of the panels, only when the owner asked for it. It can be restored."
    runs Stories::UseCases::Archive
  end
end
