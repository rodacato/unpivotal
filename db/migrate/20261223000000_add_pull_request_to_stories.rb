# The link to the pull request of a story. The app keeps and shows it, and never asks GitHub about it (N1).
class AddPullRequestToStories < ActiveRecord::Migration[8.1]
  def change
    add_column :stories, :pull_request, :string
    add_check_constraint :stories, "pull_request ~ '^https?://' AND char_length(pull_request) <= 500", name: "stories_pull_request_is_a_web_address"
  end
end
