# was is the text that the writer had in front when they began.
class CorrectNote
  extend RecordsStories

  def self.call(note, body:, was:, actor:, now: Time.current)
    return Refusal.new(:note_missing) if StoryRules.blank?(body)

    text = plain(body).strip
    note.story.project.with_lock do
      next note if note.reload.body == text
      next Refusal.new(:changed_elsewhere) if note.body != plain(was)

      note.update!(body: text)
      record(note.story, "note_corrected", { note_id: note.id }, actor:, now:)
    end
  end
end
