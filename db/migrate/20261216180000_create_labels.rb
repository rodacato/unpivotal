# The labels of a project, and which stories have each (rule 26). A label lives while some story has it: the last one to
# lose it takes it away.
class CreateLabels < ActiveRecord::Migration[8.1]
  def change
    create_table :labels do |t|
      t.references :project, null: false, foreign_key: true, index: false
      t.text :name, null: false
      t.datetime :created_at, null: false
      t.index %i[project_id name], unique: true
      t.check_constraint "name ~ '[^[:space:]]' AND name = lower(name) AND name !~ '[,:\"]'", name: "labels_are_written_once"
      t.check_constraint "char_length(name) <= 40", name: "labels_are_short"
    end

    create_table :story_labels do |t|
      t.references :story, null: false, foreign_key: true, index: false
      t.references :label, null: false, foreign_key: true
      t.datetime :created_at, null: false
      t.index %i[story_id label_id], unique: true
    end
  end
end
