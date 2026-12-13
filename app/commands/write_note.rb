class WriteNote
  extend RecordsStories

  def self.call(story, body:, actor:, now: Time.current)
    return Refusal.new(:note_missing) if body.strip.empty?

    story.project.with_lock do
      note = story.notes.create!(body: body.strip, created_at: now)
      record(story, "note_added", { note_id: note.id }, actor:, now:)
    end
  end
end
