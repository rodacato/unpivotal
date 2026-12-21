# What a token can do besides reading: leave notes, report bugs, or work stories, which is all that an agent does. A
# token keeps exactly what it could do. only_notes stays and is still written, true for any token that cannot work, so
# the previous version gives none of them more than notes.
class AddCanToAgentTokens < ActiveRecord::Migration[8.1]
  def up
    add_column :agent_tokens, :can, :string, array: true, default: [], null: false
    add_check_constraint :agent_tokens, "can <@ ARRAY['notes', 'bugs', 'work']::varchar[]", name: "agent_tokens_can"
    execute "UPDATE agent_tokens SET can = CASE WHEN only_notes THEN ARRAY['notes'] ELSE ARRAY['work'] END::varchar[]"
  end

  def down
    remove_column :agent_tokens, :can
  end
end
