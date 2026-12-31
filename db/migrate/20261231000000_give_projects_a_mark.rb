# The bytes of a logo are in a table of their own, so listing the projects never reads them. logo_version is what a page
# needs to know: that there is one, and an address that changes with it.
class GiveProjectsAMark < ActiveRecord::Migration[8.1]
  def change
    change_table :projects, bulk: true do |t|
      t.string :mark_letters
      t.string :mark_color
      t.string :logo_version
    end

    create_table :project_logos do |t|
      t.references :project, null: false, foreign_key: true, index: { unique: true }
      t.string :content_type, null: false
      t.integer :byte_size, null: false
      t.binary :data, null: false
      t.datetime :created_at, null: false
    end
  end
end
