# A number that a story had in a project it left, which still leads to it (rule 10, ADR 0006). Nothing gives that number
# again, so it is unique in its project beside the numbers of the stories.
class CreateStoryAliases < ActiveRecord::Migration[8.1]
  def change
    create_table :story_aliases do |t|
      t.references :project, null: false, foreign_key: true, index: false
      t.integer :number, null: false
      t.references :story, null: false, foreign_key: true
      t.datetime :created_at, null: false
      t.index %i[project_id number], unique: true
    end
  end
end
