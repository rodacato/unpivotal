# The tokens that exist keep doing everything that an agent does.
class AddOnlyNotesToAgentTokens < ActiveRecord::Migration[8.1]
  def change
    add_column :agent_tokens, :only_notes, :boolean, default: false, null: false
  end
end
