# Apart from the events, which hold no text of a story and are never changed.
class CreateReplacedTexts < ActiveRecord::Migration[8.1]
  def change
    create_table :replaced_texts do |t|
      t.references :story, null: false, foreign_key: true
      t.references :event, null: false, foreign_key: true, index: { unique: true }
      t.text :body, null: false
      t.datetime :created_at, null: false
    end
  end
end
