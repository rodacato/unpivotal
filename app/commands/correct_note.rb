class CorrectNote
  extend RecordsStories

  def self.call(note, body:, actor:, now: Time.current)
    return Refusal.new(:note_missing) if body.strip.empty?

    note.story.project.with_lock do
      next note if note.reload.body == body.strip

      note.update!(body: body.strip)
      record(note.story, "note_corrected", { note_id: note.id }, actor:, now:)
    end
  end
end
