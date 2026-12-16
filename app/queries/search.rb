# The stories that hold every word, in the title, the description, a note, a task or a label, in the order of the plan (rule 30).
# Capitals and accents do not matter, and a number finds every story that has it in the projects searched. Archived ones are left out.
class Search
  LONGEST = 100
  MOST = 200
  # etiqueta:pagos, or etiqueta:"con espacios", keeps only the stories with that label.
  LABEL = /(?<=\A|\s)etiqueta:(?:"([^"]*)"?|(\S*))/i

  HOLDS = <<~SQL
    unaccent(stories.title || ' ' || stories.description) ILIKE unaccent(:part)
    OR EXISTS (SELECT 1 FROM notes WHERE notes.story_id = stories.id AND unaccent(notes.body) ILIKE unaccent(:part))
    OR EXISTS (SELECT 1 FROM tasks WHERE tasks.story_id = stories.id AND unaccent(tasks.body) ILIKE unaccent(:part))
    OR EXISTS (SELECT 1 FROM story_labels JOIN labels ON labels.id = story_labels.label_id
               WHERE story_labels.story_id = stories.id AND unaccent(labels.name) ILIKE unaccent(:part))
    OR stories.number::text = :number
  SQL
  IN_ORDER = <<~SQL
    stories.state = 'accepted', array_position(ARRAY['current', 'backlog', 'icebox'], stories.list::text),
    stories.accepted_on DESC, stories.project_id, stories.position, stories.id
  SQL

  attr_reader :text

  def self.clean(text)
    text.to_s.squish.first(LONGEST)
  end

  # What a search writes to find the stories of a label.
  def self.for_label(name)
    name.include?(" ") ? %(etiqueta:"#{name}") : "etiqueta:#{name}"
  end

  def initialize(text, within:)
    @text = self.class.clean(text)
    @within = within
  end

  # The stories of each panel, by its name.
  def groups
    stories.group_by { |story| story.state == "accepted" ? "Done" : story.list.capitalize }
  end

  def stories
    @stories ||= text.empty? ? [] : found.includes(:labels, { blockers: { blocking_story: :project } }, project: :space).order(Arel.sql(IN_ORDER)).limit(MOST).to_a
  end

  def points
    stories.sum { |story| story.estimate.to_i }
  end

  def cut?
    stories.size == MOST
  end

  private

  def found
    words = text.gsub(LABEL, " ")
    words.split.reduce(labelled(@within.kept)) do |scope, word|
      scope.where(HOLDS, part: "%#{Story.sanitize_sql_like(word)}%", number: word.delete_prefix("#"))
    end
  end

  # Every label has to be there, as every word. One that cannot be written finds nothing, as a word that no story holds.
  def labelled(scope)
    text.scan(LABEL).reduce(scope) do |narrowed, (quoted, bare)|
      name = Stories::Domain::Labels.name(quoted || bare)
      next narrowed.none if name.is_a?(Stories::Domain::Refusal)

      narrowed.where(id: StoryLabel.joins(:label).where(labels: { name: }).select(:story_id))
    end
  end
end
