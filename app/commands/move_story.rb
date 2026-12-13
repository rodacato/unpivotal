# Moves an unstarted story to a place of the Icebox or the Backlog: :top, :end, or after another story.
class MoveStory
  extend RecordsStories

  def self.call(story, to:, place:, actor:, now: Time.current)
    change(story, actor:, now:) do |facts|
      next Refusal.new(:place_is_gone) unless there?(story, to, place)

      StoryRules.move(facts, to:, place:)
    end
  end

  def self.there?(story, list, place)
    %i[top end].include?(place) || story.project.stories.kept.where(list:).where.not(id: story.id).exists?(id: place)
  end
  private_class_method :there?
end
