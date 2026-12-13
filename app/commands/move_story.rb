# Moves an unstarted story to a place of the Icebox or the Backlog: :top, :end, or after another story.
class MoveStory
  extend RecordsStories

  def self.call(story, to:, place:, actor:, points: nil, now: Time.current)
    change(story, actor:, now:) do |facts|
      next Stories::Domain::Refusal.new(:place_is_gone) unless there?(story, to, place)

      outcome = Stories::Domain::Rules.move(facts, to:, place:, points:)
      next Stories::Domain::Refusal.new(:already_there) if outcome.is_a?(Stories::Domain::Change) && facts.list == to && already_there?(story, place)

      outcome
    end
  end

  def self.there?(story, list, place)
    %i[top end].include?(place) || story.project.stories.kept.where(list:).where.not(id: story.id).exists?(id: place)
  end

  def self.already_there?(story, place)
    others = others_in_list(story)
    current = previous_in_list(story)
    { top: nil, end: others.last }.fetch(place, place) == current
  end
  private_class_method :there?, :already_there?
end
