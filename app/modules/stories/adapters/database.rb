module Stories
  module Adapters
    # Keeps the stories in PostgreSQL, through Active Record. A lock on the project makes every change wait its turn.
    class Database
      include Ports::Store

      def add_story(project_id, change, title:, description:, actor:, now:)
        project = Project.find(project_id)
        project.with_lock do
          story = project.stories.create!(number: take_number(project), title:, description:, created_at: now, **columns_of(change.story, archived_at: nil))
          lists = lists_of(project).put(story.facts, change.place)
          save_place(story, lists.in(story.list))
          after = change.story.to_h.slice(:type, :list, :estimate)
          tell(story, change.event, { after:, place: { after: lists.before(story.facts).first } }, actor:, now:)
        end
      end

      def change_story(id, actor:, now:)
        story = Story.find(id)
        in_project_of(story) do
          facts, lists = story.reload.facts, lists_of(story.project)
          change = yield facts, lists
          next change if change.is_a?(Domain::Refusal)

          story.update!(columns_of(change.story, archived_at: archiving_date(story, change, now)))
          save_place(story, lists.put(change.story, change.place).in(change.story.list)) if change.place
          tell(story, change.event, change.data(from: facts, lists:), actor:, now:)
        end
      end

      # Both projects are locked in the order of their ids. Its old number stays as an alias, which an undo takes back.
      def change_project(id, project_id:, actor:, now:, back_to: nil)
        story = Story.find(id)
        ActiveRecord::Base.transaction do
          projects = Project.where(id: [ story.project_id, project_id ]).order(:id).lock.index_by(&:id)
          from, to = projects[story.reload.project_id], projects[project_id]
          next Domain::Refusal.new(:project_gone) if to.nil? || to.archived?
          next Domain::Refusal.new(:place_is_gone) unless from

          facts, left, lists = story.facts, lists_of(from), lists_of(to)
          change = yield facts, lists, home_of(from), home_of(to)
          next change if change.is_a?(Domain::Refusal)

          numbers = { before: story.number, after: back_to ? take_alias(story, to, back_to) : take_number(to) }
          story.update!(project: to, number: numbers[:after], **columns_of(change.story, archived_at: nil))
          StoryAlias.create!(project: from, number: numbers[:before], story:, created_at: now)
          carry_labels(story, from:, to:, now:)
          arrived = lists.put(change.story, change.place)
          save_place(story, arrived.in(change.story.list))
          told = change.data(from: facts, lists: left)
          told[:place][:after] = arrived.before(change.story).first
          tell(story, change.event, told.merge(project: { before: from.id, after: to.id }, number: numbers), actor:, now:)
        end
      end

      def edit_text(id, field:, actor:, now:)
        story = Story.find(id)
        in_project_of(story) do
          told = story.events.where(kind: "edited").where("data->>'field' = ?", field)
          edit = yield story.reload[field], told.order(:id).last
          next edit if edit.is_a?(Domain::Refusal)

          save_text(story, edit, { field: }, actor:, now:)
          edit
        end
      end

      def restore_text(event_id, actor:, now:)
        kept = ReplacedText.find_by!(event_id:)
        story, field = kept.story, kept.event.data.fetch("field")
        in_project_of(story) do
          edit = yield story.reload[field], kept.body
          next edit if edit.is_a?(Domain::Refusal)

          save_text(story, edit, { field:, restored: true }, actor:, now:)
        end
      end

      def add_note(story_id, note, actor:, now:)
        story = Story.find(story_id)
        in_project_of(story) do
          saved = story.notes.create!(body: note.text, lesson: note.lesson, review: note.review, created_at: now)
          tell(story, "note_added", { note_id: saved.id }, actor:, now:)
        end
      end

      def change_note(id, actor:, now:)
        note = Note.find(id)
        in_project_of(note.story) do
          edit = yield note.reload.body, note.lesson
          next edit if edit.is_a?(Domain::Refusal)
          next unless edit.told

          note.update!(body: edit.text, lesson: edit.lesson)
          tell(note.story, "note_corrected", { note_id: note.id }, actor:, now:)
        end
      end

      def add_label(story_id, name, actor:, now:)
        story = Story.find(story_id)
        in_project_of(story) do
          next Domain::Refusal.new(:archived) if story.reload.archived_at
          next if story.labels.exists?(name:)

          label = story.project.labels.find_or_create_by!(name:) { |made| made.created_at = now }
          story.story_labels.create!(label:, created_at: now)
          tell(story, "label_added", { name: }, actor:, now:)
        end
      end

      def remove_label(story_id, name, actor:, now:)
        story = Story.find(story_id)
        in_project_of(story) do
          next Domain::Refusal.new(:archived) if story.reload.archived_at
          next unless (label = story.labels.find_by(name:))

          story.story_labels.where(label:).delete_all
          label.delete unless label.story_labels.exists?
          tell(story, "label_removed", { name: }, actor:, now:)
        end
      end

      def open_tasks(story_id)
        Task.where(story_id:, done: false).count
      end

      def epics_of(story_id)
        Epic.where(project_id: Story.where(id: story_id).select(:project_id)).ids
      end

      def add_tasks(story_id, tasks, actor:, now:)
        story = Story.find(story_id)
        in_project_of(story) do
          next Domain::Refusal.new(:archived) if story.reload.archived_at

          last = story.tasks.maximum(:position) || 0
          saved = tasks.each_with_index.map do |task, index|
            story.tasks.create!(body: task.body, done: task.done, position: last + index + 1, created_at: now)
          end
          tell(story, "tasks_added", { task_ids: saved.map(&:id) }, actor:, now:)
        end
      end

      def change_task(id, actor:, now:)
        task = Task.find_by(id:)
        return Domain::Refusal.new(:task_gone) unless task

        in_project_of(task.story) do
          next Domain::Refusal.new(:task_gone) unless (task = Task.find_by(id:))
          next Domain::Refusal.new(:archived) if task.story.archived_at

          edit = yield Domain::Tasks::Item.new(body: task.body, done: task.done)
          next edit if edit.is_a?(Domain::Refusal)
          next unless edit.event

          task.update!(body: edit.item.body, done: edit.item.done)
          tell(task.story, edit.event, { task_id: task.id }, actor:, now:)
        end
      end

      def add_image(story_id, image, actor:, now:)
        story = Story.find(story_id)
        in_project_of(story) do
          next Domain::Refusal.new(:archived) if story.reload.archived_at

          saved = story.images.create!(filename: image.filename, content_type: image.content_type, byte_size: image.data.bytesize,
                                       data: image.data, created_at: now)
          tell(story, "image_added", { image_id: saved.id, filename: saved.filename }, actor:, now:)
        end
      end

      def remove_image(id, actor:, now:)
        image = Image.without_data.find_by(id:)
        return Domain::Refusal.new(:image_gone) unless image

        in_project_of(image.story) do
          next Domain::Refusal.new(:image_gone) unless (image = Image.without_data.find_by(id:))
          next Domain::Refusal.new(:archived) if image.story.archived_at

          Image.where(id:).delete_all
          tell(image.story, "image_removed", { image_id: image.id, filename: image.filename }, actor:, now:)
        end
      end

      def remove_task(id, actor:, now:)
        task = Task.find_by(id:)
        return Domain::Refusal.new(:task_gone) unless task

        in_project_of(task.story) do
          next Domain::Refusal.new(:task_gone) unless (task = Task.find_by(id:))
          next Domain::Refusal.new(:archived) if task.story.archived_at

          task.destroy!
          tell(task.story, "task_removed", { task_id: task.id, body: task.body }, actor:, now:)
        end
      end

      def block_story(id, actor:, now:)
        story = Story.find(id)
        in_project_of(story) do
          reason = yield story.reload.facts
          next reason if reason.is_a?(Domain::Refusal)

          blocker = Blocker.create!(story:, reason:, created_at: now)
          tell(story, "blocked", { blocker_id: blocker.id }, actor:, now:)
        end
      end

      # Every project of the space is locked, in the order of their ids, so two of them cannot close a cycle at once.
      def block_by_story(id, blocking_id:, actor:, now:)
        story = Story.find(id)
        space_id = story.project.space_id
        ActiveRecord::Base.transaction do
          Project.where(space_id:).order(:id).lock.load
          # It was read before the lock, and a purge may have taken it since, or either project may have changed space.
          in_space = Story.joins(:project).where(projects: { space_id: })
          next Domain::Refusal.new(:unknown_story) unless [ id, blocking_id ].all? { |story_id| in_space.exists?(story_id) }

          blocking = yield story.reload.facts, Blocker.waits_in(space_id)
          next blocking if blocking.is_a?(Domain::Refusal)

          blocker = Blocker.create!(story:, blocking_story_id: blocking, created_at: now)
          tell(story, "blocked", { blocker_id: blocker.id }, actor:, now:)
        end
      end

      def unblock_story(blocker_id, actor:, now:)
        blocker = Blocker.find(blocker_id)
        in_project_of(blocker.story) do
          next Domain::Refusal.new(:already_so) if blocker.reload.ended_at

          blocker.update!(ended_at: now)
          tell(blocker.story, "unblocked", { blocker_id: }, actor:, now:)
        end
      end

      def event(id)
        Event.find(id)
      end

      def last_event(story_id, kinds:)
        Event.where(story_id:, kind: kinds).order(:id).last
      end

      private

      def save_text(story, edit, data, actor:, now:)
        story.update!(data.fetch(:field) => edit.text)
        return unless edit.told

        tell(story, "edited", data, actor:, now:).tap do |event|
          ReplacedText.create!(story:, event:, body: edit.kept, created_at: now) if edit.kept
        end
      end

      # A story may change project while it waits for the lock, so then it waits again for the project it went to.
      def in_project_of(story)
        loop do
          project_id, moved = story.project_id, false
          kept = Project.find(project_id).with_lock do
            next moved = true unless story.reload.project_id == project_id

            yield
          end
          return kept unless moved
        end
      end

      # Under the lock of the project. A number taken is never given again, even if the story is archived or purged.
      def take_number(project)
        project.next_number.tap { |number| project.update_columns(next_number: number + 1) }
      end

      # An undo gives the story back the number it had there. The one it took in the project it leaves stays as an alias.
      def take_alias(story, project, number)
        StoryAlias.find_by!(story:, project:, number:).delete
        number
      end

      # Its labels go by name. One that no story of the project it leaves has any more goes with it.
      def carry_labels(story, from:, to:, now:)
        left = story.labels.to_a
        names = left.map(&:name)
        StoryLabel.where(story:).delete_all
        from.labels.where(id: left.map(&:id)).where.missing(:story_labels).delete_all
        names.each do |name|
          label = to.labels.find_or_create_by!(name:) { |made| made.created_at = now }
          story.story_labels.create!(label:, created_at: now)
        end
      end

      def home_of(project)
        Domain::Rules::Home.new(project_id: project.id, space_id: project.space_id)
      end

      def lists_of(project)
        rows = project.stories.kept.in_order.pluck(:list, :id, :state)
        ids = rows.group_by(&:first).transform_values { |same| same.map { |row| row[1] } }
        states = rows.select { |list, _, _| list == "current" }.to_h { |_, id, state| [ id, state ] }
        Domain::Lists.new(**ids.symbolize_keys, states:)
      end

      # At either end only this story is written. In between, the whole list is numbered again.
      def save_place(story, ids)
        others = Story.where(id: ids - [ story.id ])
        case story.id
        when ids.first then story.update_columns(position: (others.minimum(:position) || 1) - 1)
        when ids.last then story.update_columns(position: others.maximum(:position) + 1)
        else Story.where(id: ids).update_all([ "position = array_position(ARRAY[?]::bigint[], id)", ids ])
        end
      end

      def columns_of(facts, archived_at:)
        facts.to_h.except(:id, :type, :archived, :blocked).merge(story_type: facts.type, archived_at: (archived_at if facts.archived))
      end

      # Undoing a restore archives the story since the day it was archived, not since today.
      def archiving_date(story, change, now)
        return story.archived_at if story.archived_at
        return now unless change.event == "undone"

        last_event(story.id, kinds: "archived")&.created_at || now
      end

      def tell(story, kind, data, actor:, now:)
        Event.create!(story:, project: story.project, space_id: story.project.space_id, kind:, data: data.merge(actor.author), actor: actor.id, created_at: now)
      end
    end
  end
end
