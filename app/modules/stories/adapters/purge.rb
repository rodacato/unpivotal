module Stories
  module Adapters
    # Deletes a story or a whole space for good, with its history. It is not a use case: it leaves no event, cannot be
    # undone, and only a command on the server runs it.
    class Purge
      OF_A_STORY = [ ReplacedText, Event, Blocker, Note, Task, Image, StoryLabel ].freeze

      def initialize(story_or_space)
        @target = story_or_space
      end

      # How many rows of each table would go.
      def counts
        rows.to_h { |relation| [ relation.klass.table_name.to_sym, relation.count ] }
      end

      PURGED_STORY = "Una historia purgada".freeze

      # The blockers of other stories that wait for what goes.
      def waiting_outside
        Blocker.where(blocking_story_id: stories.select(:id)).where.not(story_id: stories.select(:id))
      end

      def call
        ActiveRecord::Base.transaction do
          locked_projects.order(:id).lock.load
          allow_deleting_its_history
          forget_in_waiting_stories
          rows.each(&:delete_all)
        end
      end

      private

      # Their history still reads the blocker, so it stays, ended and without the story. Ending it keeps a paused one
      # from blocking again as a sentence (rule 18).
      def forget_in_waiting_stories
        waiting_outside.update_all([ "blocking_story_id = NULL, reason = ?, ended_at = COALESCE(ended_at, ?)", PURGED_STORY, Time.current ])
      end

      # In the order that the database lets them go: first what points to others.
      def rows
        of_stories = OF_A_STORY.map { |table| table.where(story_id: stories.select(:id)) }
        return [ *of_stories, aliases, stories, labels_left_empty ] unless space?

        [ *of_stories, aliases, stories, Label.where(project_id: projects.select(:id)), Epic.where(project_id: projects.select(:id)),
          ProjectPause.where(project_id: projects.select(:id)), ProjectRepository.where(project_id: projects.select(:id)),
          ProjectLogo.where(project_id: projects.select(:id)), projects,
          Space.where(id: @target.id) ]
      end

      # Those of its stories, and those that a story left in a project that goes, wherever that story is now.
      def aliases
        own = StoryAlias.where(story_id: stories.select(:id))
        space? ? own.or(StoryAlias.where(project_id: projects.select(:id))) : own
      end

      # A label lives while a story has it, so the story that goes takes away the labels only it had.
      def labels_left_empty
        Label.where(project_id: @target.project_id).where.not(id: StoryLabel.where.not(story_id: @target.id).select(:label_id))
      end

      def stories = space? ? Story.where(project_id: projects.select(:id)) : Story.where(id: @target.id)
      def projects = Project.where(space_id: @target.id)
      def locked_projects = space? ? projects : Project.where(id: @target.project_id)
      def space? = @target.is_a?(Space)

      # The setting lasts until the transaction ends. The database reads it before it lets an event go.
      def allow_deleting_its_history
        setting = space? ? "unpivotal.purged_space" : "unpivotal.purged_story"
        connection = ActiveRecord::Base.connection
        connection.execute("SELECT set_config(#{connection.quote(setting)}, #{connection.quote(@target.id.to_s)}, true)")
      end
    end
  end
end
