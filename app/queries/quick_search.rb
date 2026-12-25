# The few stories that the project menu shows while something is written in it, from every project (rule 39). The one whose
# number was written goes first, then what is open, and in each case the project in view before the others.
class QuickSearch
  MOST = 8

  def initialize(text, here: nil)
    @projects = Project.active
    @here = here.to_s
    @search = Search.new(text, within: Story.where(project: @projects), aliases_in: @projects)
    # On its own, because a search of every project can stop at its limit before it reaches this one.
    @near = Search.new(text, within: Story.where(project: @projects.where(id: @here)))
  end

  def text = @search.text

  def stories = ranked.first(MOST)

  def more? = ranked.size > MOST

  private

  def ranked
    @ranked ||= (numbered + @near.stories + @search.stories).uniq.each_with_index.sort_by { |story, place| [ *rank(story), place ] }.map(&:first)
  end

  def rank(story)
    [ story.number == number ? 0 : 1, story.state == "accepted" ? 1 : 0, story.project_id.to_s == @here ? 0 : 1 ]
  end

  # Asked for on its own, because a short number is also part of many titles and the search stops at its limit.
  def numbered
    number ? Story.kept.where(project: @projects, number:).includes(project: :space).order(:project_id).to_a : []
  end

  def number = text[/\A#?(\d{1,9})\z/, 1]&.to_i
end
