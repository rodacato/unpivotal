# Why a story cannot move, in a sentence. An ended one stays, because the summary of an earlier day still tells it.
class CreateBlockers < ActiveRecord::Migration[8.1]
  def change
    create_table :blockers do |t|
      t.references :story, null: false, foreign_key: true
      t.string :reason, null: false
      t.datetime :ended_at
      t.timestamps
      t.check_constraint "reason ~ '[^[:space:]]'", name: "blockers_have_a_reason"
      t.check_constraint "ended_at >= created_at", name: "blockers_in_order"
    end
  end
end
