# An epic groups stories of one project and has its own order, which moves no story (rule 31).
class CreateEpics < ActiveRecord::Migration[8.1]
  def change
    create_table :epics do |t|
      t.references :project, null: false, foreign_key: true, index: false
      t.string :name, null: false
      t.text :description, null: false, default: ""
      t.integer :position, null: false
      t.timestamps
      t.index %i[project_id position]
    end

    add_reference :stories, :epic, foreign_key: true
  end
end
