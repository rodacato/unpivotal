# A story's number belongs to its project (ADR 0006). Stories that already exist keep their id as their number, so nothing
# written about them points elsewhere, and each project counts on from its largest.
class NumberStoriesPerProject < ActiveRecord::Migration[8.1]
  def up
    add_column :stories, :number, :integer
    add_column :projects, :next_number, :integer, null: false, default: 1
    execute "UPDATE stories SET number = id"
    execute <<~SQL
      UPDATE projects SET next_number = numbered.largest + 1
      FROM (SELECT project_id, max(number) AS largest FROM stories GROUP BY project_id) AS numbered
      WHERE numbered.project_id = projects.id
    SQL
    change_column_null :stories, :number, false
    add_index :stories, %i[project_id number], unique: true
  end

  def down
    remove_index :stories, %i[project_id number]
    remove_column :stories, :number
    remove_column :projects, :next_number
  end
end
