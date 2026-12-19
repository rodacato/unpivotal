# A project can live in several repositories: its front end and its API, for example. The column of before stays for one
# release, without being read, so going back to the previous version still finds what it had.
class CreateProjectRepositories < ActiveRecord::Migration[8.1]
  def up
    create_table :project_repositories do |t|
      t.references :project, null: false, foreign_key: true
      t.string :address, null: false, index: { unique: true }
      t.timestamps
    end

    execute <<~SQL
      INSERT INTO project_repositories (project_id, address, created_at, updated_at)
      SELECT id, repository, now(), now() FROM projects WHERE repository IS NOT NULL ORDER BY id
    SQL
  end

  def down
    drop_table :project_repositories
  end
end
