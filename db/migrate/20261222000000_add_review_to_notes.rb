# What a reviewer concluded in a note, so Cycle y Review reads it without reading the text.
class AddReviewToNotes < ActiveRecord::Migration[8.1]
  def change
    add_column :notes, :review, :string
    add_check_constraint :notes, "review IN ('passes', 'fails', 'incomplete')", name: "notes_review"
  end
end
