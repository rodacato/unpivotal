# The stories that hold every word, in the title, the description, a note, a task or a label, in the order of the plan (rule 30).
# Capitals and accents do not matter, and a number finds every story that has it in the projects searched. Archived ones are left out.
class Search
  LONGEST = 100
  MOST = 200
  # etiqueta:pagos, or etiqueta:"con espacios", keeps only the stories with that label.
  LABEL = /(?<=\A|\s)etiqueta:(?:"([^"]*)"?|(\S*))/i
  # epic:pagos, or epic:"con espacios", keeps only the stories of an epic with that name, in each project searched.
  EPIC = /(?<=\A|\s)epic:(?:"([^"]*)"?|(\S*))/i

  HOLDS = <<~SQL
    unaccent(stories.title || ' ' || stories.description) ILIKE unaccent(:part)
    OR EXISTS (SELECT 1 FROM notes WHERE notes.story_id = stories.id AND unaccent(notes.body) ILIKE unaccent(:part))
    OR EXISTS (SELECT 1 FROM tasks WHERE tasks.story_id = stories.id AND unaccent(tasks.body) ILIKE unaccent(:part))
    OR EXISTS (SELECT 1 FROM story_labels JOIN labels ON labels.id = story_labels.label_id
               WHERE story_labels.story_id = stories.id AND unaccent(labels.name) ILIKE unaccent(:part))
    OR stories.number::text = :number
    OR EXISTS (SELECT 1 FROM story_aliases WHERE story_aliases.story_id = stories.id AND story_aliases.number::text = :number
               AND story_aliases.project_id IN (:alias_projects))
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

  # The same for an epic, whose name has no quotes.
  def self.for_epic(name)
    name.include?(" ") ? %(epic:"#{name}") : "epic:#{name}"
  end

  # The name of the epic when the search is that and nothing else, so its panel can be named as the epic.
  def epic_only
    match = text.match(/\A#{EPIC}\z/)
    match && (match[1] || match[2]).presence
  end

  # A number that a story left in one of aliases_in also finds it, wherever it went. An agent never reads one (ADR 0006).
  def initialize(text, within:, aliases_in: Project.none)
    @text = self.class.clean(text)
    @within = within
    @alias_projects = aliases_in.ids.presence || [ nil ]
  end

  # The stories of each panel, by its name.
  def groups
    stories.group_by { |story| story.state == "accepted" ? "Done" : story.list.capitalize }
  end

  def stories
    @stories ||= text.empty? ? [] : found.includes(:labels, :epic, { blockers: { blocking_story: :project } }, project: :space).order(Arel.sql(IN_ORDER)).limit(MOST).to_a
  end

  def points
    stories.sum { |story| story.estimate.to_i }
  end

  def cut?
    stories.size == MOST
  end

  private

  def found
    words = text.gsub(LABEL, " ").gsub(EPIC, " ")
    words.split.reduce(in_epics(labelled(reached(words.split)))) do |scope, word|
      scope.where(HOLDS, part: "%#{Story.sanitize_sql_like(word)}%", number: word.delete_prefix("#"), alias_projects: @alias_projects)
    end
  end

  # The stories searched, and those that left one of the numbers written in a project whose aliases count.
  def reached(words)
    numbers = words.filter_map { |word| word.delete_prefix("#")[/\A\d{1,9}\z/]&.to_i }
    left = StoryAlias.where(project_id: @alias_projects, number: numbers).select(:story_id)
    @within.kept.or(Story.kept.where(id: left))
  end

  # Every label has to be there, as every word. One that cannot be written finds nothing, as a word that no story holds.
  def labelled(scope)
    text.scan(LABEL).reduce(scope) do |narrowed, (quoted, bare)|
      name = Stories::Domain::Labels.name(quoted || bare)
      next narrowed.none if name.is_a?(Stories::Domain::Refusal)

      narrowed.where(id: StoryLabel.joins(:label).where(labels: { name: }).select(:story_id))
    end
  end

  # As a label: every epic named has to be the story's, by its name whatever its capitals.
  def in_epics(scope)
    text.scan(EPIC).reduce(scope) do |narrowed, (quoted, bare)|
      name = (quoted || bare).squish
      next narrowed.none if name.empty?

      narrowed.where(epic_id: Epic.where("lower(epics.name) = lower(?)", name).select(:id))
    end
  end
end
