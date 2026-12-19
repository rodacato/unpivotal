# Its values are in project_repositories since the release before, which already ignored the column. Going back brings an
# empty one.
class DropRepositoryFromProjects < ActiveRecord::Migration[8.1]
  def change
    remove_index :projects, :repository, unique: true
    remove_column :projects, :repository, :string
  end
end
