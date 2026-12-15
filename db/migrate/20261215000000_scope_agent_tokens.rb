# A token can open one space or one project. Neither means the whole board, so the token goes with the place that it
# names: a scope that became empty would open everything.
class ScopeAgentTokens < ActiveRecord::Migration[8.1]
  def change
    add_reference :agent_tokens, :space, foreign_key: { on_delete: :cascade }
    add_reference :agent_tokens, :project, foreign_key: { on_delete: :cascade }
    add_check_constraint :agent_tokens, "space_id IS NULL OR project_id IS NULL", name: "agent_tokens_one_scope"
  end
end
