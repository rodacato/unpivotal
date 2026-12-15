# The stories that hold every word, in the title, the description or a note, in the order of the plan. Capitals and accents
# do not matter, and a number also finds every story that has it in the projects searched. Archived ones are left out, as in the panels.
class Search
  LONGEST = 100
  MOST = 200

  HOLDS = <<~SQL
    unaccent(stories.title || ' ' || stories.description) ILIKE unaccent(:part)
    OR EXISTS (SELECT 1 FROM notes WHERE notes.story_id = stories.id AND unaccent(notes.body) ILIKE unaccent(:part))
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

  def initialize(text, within:)
    @text = self.class.clean(text)
    @within = within
  end

  # The stories of each panel, by its name.
  def groups
    stories.group_by { |story| story.state == "accepted" ? "Done" : story.list.capitalize }
  end

  def stories
    @stories ||= text.empty? ? [] : found.includes({ blockers: { blocking_story: :project } }, project: :space).order(Arel.sql(IN_ORDER)).limit(MOST).to_a
  end

  def points
    stories.sum { |story| story.estimate.to_i }
  end

  def cut?
    stories.size == MOST
  end

  private

  def found
    text.split.reduce(@within.kept) do |scope, word|
      scope.where(HOLDS, part: "%#{Story.sanitize_sql_like(word)}%", number: word.delete_prefix("#"))
    end
  end
end
