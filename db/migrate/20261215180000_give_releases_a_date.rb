# The optional date of a release (rule 17). No other type has one.
class GiveReleasesADate < ActiveRecord::Migration[8.1]
  def change
    add_column :stories, :release_on, :date
    add_check_constraint :stories, "release_on IS NULL OR story_type = 'release'", name: "stories_only_releases_have_a_date"
  end
end
