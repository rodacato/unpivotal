# Saves the title or the description. was is the text that the writer had in front when they began.
class EditStory
  extend RecordsStories

  FIELDS = %w[title description].freeze
  ONE_EVENT_EVERY = 30.minutes

  def self.call(story, field:, text:, was:, actor:, now: Time.current)
    return Stories::Domain::Refusal.new(:unknown_field) unless FIELDS.include?(field)

    text = field == "title" ? text.squish : plain(text)
    return Stories::Domain::Refusal.new(:title_missing) if field == "title" && Stories::Domain::Rules.blank?(text)

    story.project.with_lock do
      saved = story.reload[field]
      next story if saved == text
      next Stories::Domain::Refusal.new(:changed_elsewhere) if plain(saved) != plain(was)

      story.update!(field => text)
      record(story, "edited", { field: }, actor:, now:) unless just_told?(story, field, now)
      story
    end
  end

  def self.just_told?(story, field, now)
    story.events.where(kind: "edited", created_at: (now - ONE_EVENT_EVERY)..).exists?([ "data->>'field' = ?", field ])
  end
  private_class_method :just_told?
end
