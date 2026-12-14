# Where the code of a project is, so an agent that works there finds it. Nobody asks that address for anything.
class AddRepositoryToProjects < ActiveRecord::Migration[8.1]
  def change
    add_column :projects, :repository, :string
    add_index :projects, :repository, unique: true
  end
end
