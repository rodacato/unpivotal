class CreateTheBoard < ActiveRecord::Migration[8.1]
  def change
    create_table :spaces do |t|
      t.string :name, null: false
      t.timestamps
      t.index "lower(name)", unique: true
    end

    create_table :projects do |t|
      t.references :space, null: false, foreign_key: true
      t.string :name, null: false
      t.integer :starting_velocity, null: false, default: 5
      t.date :began_on, null: false
      t.string :open_panels, array: true, null: false, default: %w[current backlog icebox]
      t.timestamps
      t.index "space_id, lower(name)", unique: true
      t.check_constraint "starting_velocity BETWEEN 1 AND 100", name: "projects_starting_velocity"
    end

    create_table :project_pauses do |t|
      t.references :project, null: false, foreign_key: true, index: false
      t.date :paused_on, null: false
      t.date :resumed_on
      t.timestamps
      t.index :project_id
      t.index :project_id, unique: true, where: "resumed_on IS NULL", name: "project_pauses_only_one_open"
      t.check_constraint "resumed_on >= paused_on", name: "project_pauses_in_order"
    end

    # The id is the story's number: unique across the app and never reused.
    create_table :stories do |t|
      t.references :project, null: false, foreign_key: true, index: false
      t.string :story_type, null: false
      t.string :title, null: false
      t.text :description, null: false, default: ""
      t.string :state, null: false, default: "unstarted"
      t.string :list, null: false
      t.integer :position, null: false, default: 0
      t.integer :estimate
      t.text :rejection_reason
      t.date :accepted_on
      t.datetime :archived_at
      t.timestamps
      t.index %i[project_id list position]

      t.check_constraint "title ~ '[^[:space:]]'", name: "stories_have_a_title"
      t.check_constraint "story_type IN ('feature', 'bug', 'chore', 'release')", name: "stories_type"
      t.check_constraint "state IN ('unstarted', 'started', 'finished', 'delivered', 'accepted')", name: "stories_state"
      t.check_constraint "list IN ('icebox', 'backlog')", name: "stories_list"
      t.check_constraint "estimate IN (0, 1, 2, 3, 5, 8)", name: "stories_estimate"
      t.check_constraint "story_type = 'feature' OR estimate IS NULL", name: "stories_only_features_have_points"
      t.check_constraint "list = 'backlog' OR state = 'unstarted'", name: "stories_icebox_is_unstarted"
      t.check_constraint "list = 'icebox' OR story_type <> 'feature' OR estimate IS NOT NULL", name: "stories_plan_is_estimated"
      t.check_constraint "(state = 'accepted') = (accepted_on IS NOT NULL)", name: "stories_accepted_on"
    end

    create_table :notes do |t|
      t.references :story, null: false, foreign_key: true
      t.text :body, null: false
      t.timestamps
      t.check_constraint "body ~ '[^[:space:]]'", name: "notes_have_a_body"
    end

    create_table :events do |t|
      t.references :space, null: false, foreign_key: true
      t.references :project, null: false, foreign_key: true
      t.references :story, null: false, foreign_key: true
      t.string :kind, null: false
      t.jsonb :data, null: false, default: {}
      t.string :actor, null: false
      t.datetime :created_at, null: false
    end

    add_column :owners, :sidebar_folded, :boolean, null: false, default: false

    reversible do |direction|
      direction.up { protect_the_history }
      direction.down { execute "DROP FUNCTION refuse_to_rewrite_history() CASCADE" }
    end
  end

  private

  def protect_the_history
    execute <<~SQL
      CREATE FUNCTION refuse_to_rewrite_history() RETURNS trigger LANGUAGE plpgsql AS $$
      BEGIN
        RAISE EXCEPTION 'events are history: % is refused', TG_OP;
      END
      $$;

      CREATE TRIGGER events_are_never_changed BEFORE UPDATE OR DELETE ON events
        FOR EACH ROW EXECUTE FUNCTION refuse_to_rewrite_history();

      CREATE TRIGGER events_are_never_truncated BEFORE TRUNCATE ON events
        FOR EACH STATEMENT EXECUTE FUNCTION refuse_to_rewrite_history();
    SQL
  end
end
