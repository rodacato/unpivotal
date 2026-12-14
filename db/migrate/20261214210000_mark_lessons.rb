# A lesson is a note that keeps a mistake from happening again in its project.
class MarkLessons < ActiveRecord::Migration[8.1]
  def change
    add_column :notes, :lesson, :boolean, null: false, default: false
  end
end
