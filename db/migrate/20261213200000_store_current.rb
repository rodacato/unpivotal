# Current becomes a list that the owner fills. It starts with what the old calculation showed in it.
class StoreCurrent < ActiveRecord::Migration[8.1]
  def up
    replace_constraints "list IN ('icebox', 'current', 'backlog')"
    execute "UPDATE stories SET list = 'current' WHERE state <> 'unstarted'"
    # The points of each plan, end to end. No project has closed three weeks yet, so its velocity is the starting one.
    execute <<~SQL
      UPDATE stories SET list = 'current' FROM (
        SELECT stories.id, projects.starting_velocity AS velocity, sum(coalesce(estimate, 0)) OVER (
          PARTITION BY project_id ORDER BY state = 'unstarted', position, stories.id
        ) AS points
        FROM stories JOIN projects ON projects.id = project_id
        WHERE list <> 'icebox' AND archived_at IS NULL AND story_type <> 'release'
          AND (accepted_on IS NULL OR accepted_on >= date_trunc('week', current_date))
      ) AS laid
      WHERE stories.id = laid.id AND state = 'unstarted' AND laid.points <= laid.velocity
    SQL
    number_again "current"
    add_check_constraint :stories, "list = 'current' OR state = 'unstarted'", name: "stories_in_progress_are_in_current"
  end

  def down
    remove_check_constraint :stories, name: "stories_in_progress_are_in_current"
    execute "UPDATE stories SET position = position - 1000000, list = 'backlog' WHERE list = 'current'"
    number_again "backlog"
    replace_constraints "list IN ('icebox', 'backlog')"
    add_check_constraint :stories, "list = 'backlog' OR state = 'unstarted'", name: "stories_icebox_is_unstarted"
  end

  private

  def replace_constraints(lists)
    remove_check_constraint :stories, name: "stories_icebox_is_unstarted", if_exists: true
    remove_check_constraint :stories, name: "stories_list"
    add_check_constraint :stories, lists, name: "stories_list"
  end

  # What is in progress goes first, as the old screen showed it.
  def number_again(list)
    execute <<~SQL
      UPDATE stories SET position = placed.place FROM (
        SELECT id, row_number() OVER (PARTITION BY project_id ORDER BY #{"state = 'unstarted'," if list == "current"} position, id) AS place
        FROM stories WHERE list = '#{list}'
      ) AS placed
      WHERE stories.id = placed.id
    SQL
  end
end
