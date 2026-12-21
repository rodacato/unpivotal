# What a token can do besides reading: leave notes, report bugs, or work stories, which is all that an agent does. A
# token keeps exactly what it could do. can stays NULL where it was never written, as in a token that the previous
# version creates during a deploy or after a rollback, and such a token is read from only_notes as before. only_notes
# is still written, true for any token that cannot work stories, so the previous version gives those notes at most: a
# token that only reads, or only reports bugs, would gain notes there.
class AddCanToAgentTokens < ActiveRecord::Migration[8.1]
  def up
    add_column :agent_tokens, :can, :string, array: true
    add_check_constraint :agent_tokens, "can <@ ARRAY['notes', 'bugs', 'work']::varchar[]", name: "agent_tokens_can"
    execute "UPDATE agent_tokens SET can = CASE WHEN only_notes THEN ARRAY['notes'] ELSE ARRAY['work'] END::varchar[]"
  end

  def down
    remove_column :agent_tokens, :can
  end
end
