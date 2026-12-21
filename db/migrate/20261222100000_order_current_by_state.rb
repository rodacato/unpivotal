# Current is ordered by state first, as in Tracker, and by the owner within each state. The order of before is kept inside
# each state; going back leaves it grouped, which the previous version reads as any other order.
class OrderCurrentByState < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      UPDATE stories SET position = grouped.place
      FROM (
        SELECT id, row_number() OVER (
          PARTITION BY project_id
          ORDER BY array_position(ARRAY['accepted', 'delivered', 'finished', 'started', 'unstarted'], state::text), position, id
        ) AS place
        FROM stories WHERE list = 'current'
      ) AS grouped
      WHERE stories.id = grouped.id
    SQL
  end

  def down; end
end
