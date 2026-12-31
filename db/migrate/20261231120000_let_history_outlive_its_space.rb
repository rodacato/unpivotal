# A project can change space, and its events keep the space and the project where each thing happened. So those two are
# no longer references: a purge of the space it left would fail on them. What a purge of a space lets go is the history
# of the stories that are in it now.
class LetHistoryOutliveItsSpace < ActiveRecord::Migration[8.1]
  def up
    remove_foreign_key :events, :spaces
    remove_foreign_key :events, :projects
    allow_deleting <<~SQL
      EXISTS (SELECT FROM public.stories JOIN public.projects ON projects.id = stories.project_id
              WHERE stories.id = OLD.story_id AND projects.space_id::text = current_setting('unpivotal.purged_space', true))
    SQL
  end

  def down
    allow_deleting "OLD.space_id::text = current_setting('unpivotal.purged_space', true)"
    add_foreign_key :events, :projects
    add_foreign_key :events, :spaces
  end

  private

  def allow_deleting(of_the_purged_space)
    execute <<~SQL
      CREATE OR REPLACE FUNCTION refuse_to_rewrite_history() RETURNS trigger LANGUAGE plpgsql AS $$
      BEGIN
        IF TG_OP = 'DELETE' THEN
          IF OLD.story_id::text = current_setting('unpivotal.purged_story', true)
            OR #{of_the_purged_space.strip} THEN
            RETURN OLD;
          END IF;
        END IF;
        RAISE EXCEPTION 'events are history: % is refused', TG_OP;
      END
      $$;
    SQL
  end
end
