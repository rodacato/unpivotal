# Existing stories keep their id as their number (ADR 0006). Projects count on from the last id ever given, because a
# purged story left no trace of its project and its number must not come back.
class NumberStoriesPerProject < ActiveRecord::Migration[8.1]
  def up
    add_column :stories, :number, :integer
    add_column :projects, :next_number, :integer, null: false, default: 1
    execute "UPDATE stories SET number = id"
    execute "UPDATE projects SET next_number = (SELECT last_value + 1 FROM stories_id_seq)"
    change_column_null :stories, :number, false
    add_index :stories, %i[project_id number], unique: true
  end

  def down
    remove_index :stories, %i[project_id number]
    remove_column :stories, :number
    remove_column :projects, :next_number
  end
end
