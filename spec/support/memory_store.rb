# Keeps stories in memory, so a use case can be tested without a database.
class MemoryStore
  include Stories::Ports::Store

  Event = Data.define(:kind, :actor, :created_at)

  attr_reader :events

  def initialize(*stories)
    @stories = stories.to_h { |story| [ story.id, story ] }
    @events = []
  end

  def find(id) = @stories.fetch(id)

  def change_story(id, actor:, now:)
    outcome = yield find(id)
    return outcome if outcome.is_a?(Stories::Domain::Refusal)

    @stories[id] = outcome.story
    Event.new(kind: outcome.event, actor:, created_at: now).tap { |event| @events << event }
  end
end
