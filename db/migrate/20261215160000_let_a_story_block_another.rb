# A blocker is a sentence or a story of the same space (rule 18), never both.
class LetAStoryBlockAnother < ActiveRecord::Migration[8.1]
  def change
    add_reference :blockers, :blocking_story, foreign_key: { to_table: :stories }
    change_column_null :blockers, :reason, true
    add_check_constraint :blockers, "(blocking_story_id IS NULL) <> (reason IS NULL)", name: "blockers_are_a_sentence_or_a_story"
    add_check_constraint :blockers, "blocking_story_id <> story_id", name: "blockers_are_another_story"
  end
end
