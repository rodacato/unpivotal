# The stories that hold every word, in the title, the description, a note, a task or a label, in the order of the plan (rule 30).
# Capitals and accents do not matter, and a number finds every story that has it in the projects searched. Archived ones are left out.
class Search
  LONGEST = 100
  MOST = 200
  # etiqueta:pagos, or etiqueta:"con espacios", keeps only the stories with that label, and epic:pagos those of an epic with
  # that name in each project searched. One pattern reads both, so a quoted name may hold the other's word. label: is
  # etiqueta: in English, and either works whatever the language of the interface.
  FILTER = /(?<=\A|\s)(etiqueta|label|epic):(?:"([^"]*)"?|(\S*))/i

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
    COALESCE(stories.accepted_on < :this_week, false), array_position(ARRAY['current', 'backlog', 'icebox'], stories.list::text),
    CASE WHEN stories.accepted_on < :this_week THEN stories.accepted_on END DESC, stories.project_id, stories.position, stories.id
  SQL

  attr_reader :text

  def self.clean(text)
    text.to_s.squish.first(LONGEST)
  end

  # Letters and signs that unaccent writes as another one and that hold no accent to take off, each above its plain one.
  ALONE = "øłđðıħŧ‘’‛′“”‟″‐‑‒–—―−"
  PLAIN = %q(olddiht''''""""-)

  # A text without capitals or accents, letter by letter, so a place in it is the same place in the text. The database
  # compares with unaccent, which knows more signs and spells out some, such as ß: those are only not found here.
  def self.fold(text)
    text.gsub(/[\p{Latin}\p{Greek}ёЁ&&[^[:ascii:]]]/) { |letter| letter.unicode_normalize(:nfd)[0].downcase[0] }.downcase.tr(ALONE, PLAIN)
  end

  # What a search writes to find the stories of a label.
  def self.for_label(name)
    filter = I18n.t("searches.label_filter")
    name.include?(" ") ? %(#{filter}:"#{name}") : "#{filter}:#{name}"
  end

  # The same for an epic, whose name has no quotes.
  def self.for_epic(name)
    name.include?(" ") ? %(epic:"#{name}") : "epic:#{name}"
  end

  # The name of the epic when the search is that and nothing else, so its panel can be named as the epic.
  def epic_only
    match = text.match(/\A#{FILTER}\z/)
    match && match[1].casecmp?("epic") ? (match[2] || match[3]).presence : nil
  end

  # A number that a story left in one of aliases_in also finds it, wherever it went among the projects of
  # reaching. An agent never reads one (ADR 0006).
  def initialize(text, within:, aliases_in: Project.none, reaching: Project.active)
    @text = self.class.clean(text)
    @within = within
    @alias_projects = aliases_in.ids.presence || [ nil ]
    @reaching = reaching
  end

  # What was written besides the filters.
  def words = text.gsub(FILTER, " ").split

  # The stories of each panel, by its name and in the order of the plan. What was accepted this week is still in Current.
  def groups
    stories.group_by { |story| story.accepted_on&.before?(this_week) ? "Done" : story.list.capitalize }
  end

  def stories
    read.first(MOST)
  end

  def points
    stories.sum { |story| story.estimate.to_i }
  end

  def cut?
    read.size > MOST
  end

  private

  def this_week = @this_week ||= Iteration.monday_of(Date.current)

  def in_order = Arel.sql(Story.sanitize_sql_array([ IN_ORDER, { this_week: } ]))

  # One more than those shown, which says whether any was left out.
  def read
    @read ||= text.empty? ? [] : found.includes(:labels, :epic, { blockers: { blocking_story: :project } }, project: :space).order(in_order).limit(MOST + 1).to_a
  end

  def found
    words.reduce(filtered(reached(words))) do |scope, word|
      scope.where(HOLDS, part: "%#{Story.sanitize_sql_like(word)}%", number: word.delete_prefix("#"), alias_projects: @alias_projects)
    end
  end

  # The stories searched, and those that left one of the numbers written in a project whose aliases count, if they
  # are now in one that the search may reach: none that is archived.
  def reached(words)
    numbers = words.filter_map { |word| word.delete_prefix("#")[/\A\d{1,9}\z/]&.to_i }
    left = StoryAlias.where(project_id: @alias_projects, number: numbers).select(:story_id)
    @within.kept.or(Story.kept.where(id: left, project: @reaching))
  end

  # Every label and epic named has to be the story's, as every word.
  def filtered(scope)
    text.scan(FILTER).reduce(scope) do |narrowed, (kind, quoted, bare)|
      kind.casecmp?("epic") ? in_epic(narrowed, quoted || bare) : labelled(narrowed, quoted || bare)
    end
  end

  # A label that cannot be written finds nothing, as a word that no story holds.
  def labelled(scope, written)
    name = Stories::Domain::Labels.name(written)
    return scope.none if name.is_a?(Stories::Domain::Refusal)

    scope.where(id: StoryLabel.where(label_id: named(Label, name)).select(:story_id))
  end

  def in_epic(scope, written)
    name = written.squish
    return scope.none if name.empty?

    scope.where(epic_id: named(Epic, name))
  end

  # By its name, whatever its capitals and accents. A project that has that very name, accents included, gives only that
  # one, so opening an epic or a label never shows the stories of another.
  def named(records, name)
    alike = records.where("lower(unaccent(name)) = lower(unaccent(?))", name)
    exact = records.where("lower(name) = lower(?)", name)
    alike.where.not(project_id: exact.select(:project_id)).or(exact).select(:id)
  end
end
