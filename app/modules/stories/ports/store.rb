module Stories
  module Ports
    # What the use cases need from the place where stories are kept. Every adapter passes spec/support/a_story_store.rb.
    #
    # A method with a block gives it what is saved now, and nothing else can change it until the block answers. The block
    # returns what to save, or a Refusal, which saves nothing and comes back as it is. What is saved and its event are
    # saved together or not at all. actor is an Actor, and its event keeps what it says of itself.
    module Store
      # Saves a Change that creates a story. Returns its event.
      def add_story(project_id, change, title:, description:, actor:, now:) = raise(NotImplementedError)

      # Gives the block the Facts of the story and the Lists of its project, and saves the Change. Returns its event.
      def change_story(id, actor:, now:, &rule) = raise(NotImplementedError)

      # Gives the block the Facts, the Lists of the project it goes to and both Rules::Homes, and saves the Change there.
      # It takes that project's next number, or back_to the alias it left there. Only the database keeps two projects.
      def change_project(id, project_id:, actor:, now:, back_to: nil, &rule) = raise(NotImplementedError)

      # Gives the block the text and the event that last told an edit of it, or nil, and saves the Texts::Edit. Returns it.
      # What the edit kept is saved with its event.
      def edit_text(id, field:, actor:, now:, &rule) = raise(NotImplementedError)

      # Gives the block the text that the story has now and the one that was kept with that event, and saves the Texts::Edit.
      # Returns its event.
      def restore_text(event_id, actor:, now:, &rule) = raise(NotImplementedError)

      # Saves a new Texts::Entry. Returns its event.
      def add_note(story_id, note, actor:, now:) = raise(NotImplementedError)

      # Gives the block the text of the note and whether it is a lesson, and saves the Texts::Entry. Returns its event, or nil when there was nothing to tell.
      def change_note(id, actor:, now:, &rule) = raise(NotImplementedError)

      # Saves Tasks::Items after the tasks that the story has. Returns their event, or a Refusal when the story is archived.
      def add_tasks(story_id, tasks, actor:, now:) = raise(NotImplementedError)

      # Saves an Images::Item in the story. Returns its event, or a Refusal when the story is archived.
      def add_image(story_id, image, actor:, now:) = raise(NotImplementedError)

      # Removes an image and its bytes. Its event keeps only the name. Returns the event, or a Refusal when the image is gone
      # or the story is archived.
      def remove_image(id, actor:, now:) = raise(NotImplementedError)

      # Gives the story the label of its project with that name, made if no story had it. Returns its event, or nil when the
      # story had it already, or a Refusal when the story is archived.
      def add_label(story_id, name, actor:, now:) = raise(NotImplementedError)

      # Takes the label from the story, and from the project when no other story has it. Returns its event, or nil when the
      # story did not have it, or a Refusal when the story is archived.
      def remove_label(story_id, name, actor:, now:) = raise(NotImplementedError)

      # How many tasks of the story are not done. Inside the block of change_story, no task changes before the change is saved.
      def open_tasks(story_id) = raise(NotImplementedError)

      # The ids of the epics of the story's project. Inside the block of change_story, the story keeps its project.
      def epics_of(story_id) = raise(NotImplementedError)

      # Gives the block the Tasks::Item as it is saved, and saves the Tasks::Edit. Returns its event, or nil when there was
      # nothing to tell, or a Refusal when the task is gone or the story is archived.
      def change_task(id, actor:, now:, &rule) = raise(NotImplementedError)

      # Removes a task. Its event keeps the text. Returns the event, or a Refusal when the task is gone or the story is archived.
      def remove_task(id, actor:, now:) = raise(NotImplementedError)

      # Gives the block the Facts of the story, and saves the sentence that blocks it. Returns its event.
      def block_story(id, actor:, now:, &rule) = raise(NotImplementedError)

      # Gives the block the Facts of the story and the pairs [waiting, blocking] of the space's story blockers that have not
      # ended, and saves the story that blocks it. No other blocker of the space is saved meanwhile. Returns its event.
      def block_by_story(id, blocking_id:, actor:, now:, &rule) = raise(NotImplementedError)

      # Ends a blocker. Returns its event, or a Refusal when it had already ended.
      def unblock_story(blocker_id, actor:, now:) = raise(NotImplementedError)

      # An event has id, story_id, kind, the id of its actor, created_at and data, with the names of data as text.
      def event(id) = raise(NotImplementedError)

      def last_event(story_id, kinds:) = raise(NotImplementedError)
    end
  end
end
