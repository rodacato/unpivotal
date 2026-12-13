# Undoes the last change of a story, and only the last. Texts and notes are corrected, not undone.
class UndoChange
  extend RecordsStories

  UNDOABLE = %w[started finished delivered accepted rejected estimated type_changed moved archived restored].freeze

  def self.call(event, actor:, now: Time.current)
    change(event.story, actor:, now:) do |facts|
      last = event.story.events.where(kind: [ *UNDOABLE, "undone" ]).last
      next Refusal.new(:nothing_to_undo) unless last == event && UNDOABLE.include?(last.kind)

      StoryRules.undo(facts, event: last.kind, before: before(last), place: place(last), today: now.in_time_zone.to_date)
    end
  end

  def self.before(event)
    event.data.fetch("before").symbolize_keys.tap do |facts|
      facts[:accepted_on] &&= Date.iso8601(facts[:accepted_on])
    end
  end

  def self.place(event)
    event.data["place"] && (event.data.dig("place", "before") || :top)
  end
  private_class_method :before, :place
end
