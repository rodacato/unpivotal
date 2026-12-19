# What the owner wrote where a blocker goes: a sentence, or "#14" and "Proyecto #14" for a story of the space (rule 18).
module ReadsBlockers
  # A blocker as read: the story that blocks, or nil for a sentence; or the refusal and the words that fill it.
  Read = Data.define(:blocking, :named, :refusal, :words)

  private

  def read_blocker(project, text)
    reference = Stories::Domain::Rules.reference(text)
    return Read.new(blocking: nil, named: nil, refusal: nil, words: {}) unless reference

    named = [ reference.project, "##{reference.number}" ].compact.join(" ")
    found = reference.project ? project.space.projects.active.find_by("lower(name) = lower(?)", reference.project) : project
    return unknown_project(project, reference.project) unless found

    blocking = found.stories.find_by(number: reference.number)
    return Read.new(blocking: nil, named:, refusal: Stories::Domain::Refusal.new(:unknown_story), words: { story: named }) unless blocking

    Read.new(blocking:, named:, refusal: nil, words: { story: named })
  end

  def unknown_project(project, name)
    names = project.space.projects.active.order(:name).pluck(:name).join(", ")
    Read.new(blocking: nil, named: nil, refusal: Stories::Domain::Refusal.new(:unknown_project), words: { name:, names: })
  end

  # Saves the blocker of a story that exists, through the use case that its kind needs.
  def block_with(story_id, read, text)
    return Stories::UseCases::Block.new.call(story_id, reason: text, actor: Current.actor) unless read.blocking

    Stories::UseCases::BlockBy.new.call(story_id, blocking_id: read.blocking.id, actor: Current.actor)
  end
end
