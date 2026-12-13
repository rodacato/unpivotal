module Importing
  module Ports
    # The place that receives what is imported.
    module Tracker
      # Everything the block saves stays, or nothing does when it is interrupted.
      def all_or_nothing(&block) = raise(NotImplementedError)

      # Returns Success with the number of the project, or Failure with a Refusal.
      def add_project(name:, space:, starting_velocity:) = raise(NotImplementedError)

      # Adds a story on top of the Icebox or at the end of the Backlog, and takes it through the steps. Returns a result.
      def add_story(project_id, item, panel:, steps: []) = raise(NotImplementedError)
    end
  end
end
