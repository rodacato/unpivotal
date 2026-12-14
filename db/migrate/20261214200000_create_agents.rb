# The agents that work for the owner, and what opens the app to each one. The history names them by their handle and never
# points here, so it can be read without these tables.
class CreateAgents < ActiveRecord::Migration[8.1]
  def change
    create_table :agents do |t|
      t.string :handle, null: false
      t.string :name, null: false
      t.string :tool, null: false
      t.string :role
      t.datetime :turned_off_at
      t.timestamps
      t.index :handle, unique: true
      t.check_constraint "role IN ('implementation', 'review')", name: "agents_role"
    end

    create_table :agent_tokens do |t|
      t.references :agent, null: false, foreign_key: true, index: false
      # The token itself is shown once and kept nowhere.
      t.string :digest, null: false
      t.string :computer, null: false
      t.datetime :last_used_at
      t.datetime :revoked_at
      t.timestamps
      t.index :digest, unique: true
      t.index "agent_id, lower(computer)", unique: true, where: "revoked_at IS NULL", name: "index_agent_tokens_one_per_computer"
    end
  end
end
