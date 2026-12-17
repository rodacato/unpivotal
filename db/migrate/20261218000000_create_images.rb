# The bytes live in the database, so the nightly copy, moving an installation and purging hold them as every other row.
class CreateImages < ActiveRecord::Migration[8.1]
  def change
    create_table :images do |t|
      t.references :story, null: false, foreign_key: true
      t.string :filename, null: false
      t.string :content_type, null: false
      t.integer :byte_size, null: false
      t.binary :data, null: false
      t.datetime :created_at, null: false
    end
  end
end
