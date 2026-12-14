module Agents
  # A story as an agent reads it.
  module Card
    module_function

    def brief(story)
      {
        story: story.id, title: story.title, type: story.story_type, state: story.state, list: story.list, points: story.estimate,
        waits_for: story.blockers.map { |blocker| { blocker: blocker.id, reason: blocker.reason } }.presence,
        rejected_because: story.rejection_reason, archived: (true if story.archived_at)
      }.compact
    end

    def whole(story)
      brief(story).merge(
        project: story.project.name, space: story.project.space.name, description: story.description,
        text_version: text_version(story), notes: notes(story.notes, of: story)
      )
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
