module Agents
  # A story as an agent reads it.
  module Card
    module_function

    OUT_OF_REACH = "Otra historia".freeze

    # token is the one that asks, so a blocker names no project that it does not reach.
    def brief(story, token:)
      {
        story: story.number, title: story.title, type: story.story_type, state: story.state, list: story.list, points: story.estimate,
        labels: story.labels.map(&:name).presence, epic: story.epic&.name, waits_for: story.blockers.map { |blocker| waits_for(blocker, story, token) }.presence,
        rejected_because: story.rejection_reason, pull_request: story.pull_request, archived: (true if story.archived_at)
      }.compact
    end

    def whole(story, token:)
      brief(story, token:).merge(
        blocks: blocks(story, token).presence,
        project: story.project.name, space: story.project.space.name, description: story.description,
        text_version: text_version(story), last_change: last_change(story), tasks: tasks(story), notes: notes(story.notes, of: story),
        images: images(story).each_with_index.map { |image, index| image_line(image, index + 1) }.presence
      ).compact
    end

    # Numbered in their order inside the story, so no id leaves the app (ADR 0006). Bytes are read only by read_image.
    def images(story)
      story.images.without_data.to_a
    end

    def image_line(image, number)
      { image: number, name: image.filename, type: image.content_type, kilobytes: (image.byte_size / 1024.0).ceil }
    end

    # In order. task is the id that check_task takes, which stays the same when another task is removed.
    def tasks(story)
      story.tasks.map { |task| { task: task.id, text: task.body, done: task.done } }
    end

    def waits_for(blocker, story, token)
      blocking = blocker.blocking_story
      return { blocker: blocker.id, reason: blocker.reason } unless blocking
      return { blocker: blocker.id, reason: OUT_OF_REACH } unless token.projects.exists?(blocking.project_id)

      { blocker: blocker.id, story: blocking.number, project: (blocking.project.name if blocking.project_id != story.project_id) }.compact
    end

    # A story outside the token is left out, so the card says nothing of what is there.
    def blocks(story, token)
      story.waiting_stories.select { |other| token.projects.exists?(other.project_id) }.map do |other|
        { story: other.number, project: (other.project.name if other.project_id != story.project_id) }.compact
      end
    end

    # What an undo would take back. There is nothing after another undo.
    def last_change(story)
      event = story.events.where(kind: [ *Stories::Domain::Rules::UNDOABLE, "undone" ]).last
      return if event.nil? || event.kind == "undone"

      { change: event.id, what: event.kind, by: name(Actor.of(event)), at: event.created_at.iso8601 }
    end

    def notes(notes, of:)
      authors = Journal::Queries::NoteAuthors.of(of)
      notes.map do |note|
        { note: note.id, at: note.created_at.iso8601, by: name(authors[note.id]&.wrote), lesson: (true if note.lesson), text: note.body }.compact
      end
    end

    # Changes with the title or the description, so an edit can say which ones it started from.
    def text_version(story)
      Digest::SHA256.hexdigest([ story.title, story.description ].join("\0")).first(12)
    end

    def name(actor)
      return if actor.nil?

      actor.agent? ? [ actor.id.delete_prefix(Actor::AGENT), actor.role ].compact.join(", ") : actor.id
    end
  end
end
