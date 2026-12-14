# History can be deleted only by a purge, which names in its transaction the one story or space that goes away. It still
# can never be changed or truncated.
class LetAPurgeDeleteHistory < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      CREATE OR REPLACE FUNCTION refuse_to_rewrite_history() RETURNS trigger LANGUAGE plpgsql AS $$
      BEGIN
        IF TG_OP = 'DELETE' THEN
          IF OLD.story_id::text = current_setting('unpivotal.purged_story', true)
            OR OLD.space_id::text = current_setting('unpivotal.purged_space', true) THEN
            RETURN OLD;
          END IF;
        END IF;
        RAISE EXCEPTION 'events are history: % is refused', TG_OP;
      END
      $$;
    SQL
  end

  def down
    execute <<~SQL
      CREATE OR REPLACE FUNCTION refuse_to_rewrite_history() RETURNS trigger LANGUAGE plpgsql AS $$
      BEGIN
        RAISE EXCEPTION 'events are history: % is refused', TG_OP;
      END
      $$;
    SQL
  end
end
