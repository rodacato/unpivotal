# The steps of a story (rule 33). A removed task leaves the table, and its text stays in the event that removed it.
class CreateTasks < ActiveRecord::Migration[8.1]
  def change
    create_table :tasks do |t|
      t.references :story, null: false, foreign_key: true, index: false
      t.text :body, null: false
      t.boolean :done, null: false, default: false
      t.integer :position, null: false
      t.timestamps
      t.index %i[story_id position]
      t.check_constraint "body ~ '[^[:space:]]'", name: "tasks_have_a_body"
      t.check_constraint "char_length(body) <= 250", name: "tasks_are_short"
    end
  end
end
