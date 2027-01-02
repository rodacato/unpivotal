# Where the stories of a search hold what was searched for, when their rows do not show it: the title, the number and the
# first labels are in view, and a task, a note, the description and the other labels are not.
class SearchMatches
  # word is folded, as Search.fold leaves it, and text is as it was written, with each accent in its letter.
  Match = Data.define(:source, :text, :word)

  def initialize(search)
    @words = search.words.map { |word| folded(word) }.uniq
    @stories = search.stories
  end

  # The first place that holds a word out of view. Nil when all are in view, or the story came by a number that it had.
  def of(story)
    words = @words.reject { |word| in_view?(story, word) }
    return if words.empty?

    places(story).each do |source, text|
      text = composed(text)
      folded = Search.fold(text)
      word = words.find { |each| folded.include?(each) }
      return Match.new(source:, text:, word:) if word
    end
    nil
  end

  private

  def in_view?(story, word)
    word.delete_prefix("#") == story.number.to_s || [ story.title, *story.labels.first(Story::LABELS_IN_A_ROW).map(&:name) ].any? { |text| folded(text).include?(word) }
  end

  def places(story)
    [ *tasks[story.id].to_a.map { |task| [ :task, task.body ] }, *notes[story.id].to_a.map { |note| [ :note, note.body ] },
      [ :description, story.description ], *story.labels.drop(Story::LABELS_IN_A_ROW).map { |label| [ :label, label.name ] } ]
  end

  # An accent can be written apart from its letter, as macOS does. Search.fold reads the two as one letter only once composed.
  def composed(text) = text.unicode_normalize(:nfc)

  def folded(text) = Search.fold(composed(text))

  def tasks = @tasks ||= Task.where(story_id: @stories.map(&:id)).order(:position, :id).group_by(&:story_id)

  def notes = @notes ||= Note.where(story_id: @stories.map(&:id)).order(created_at: :desc, id: :desc).group_by(&:story_id)
end
