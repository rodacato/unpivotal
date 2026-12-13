# Takes a story one step along its path, or back with a Reject. Accept is a use case of Stories.
class ChangeState
  extend RecordsStories

  STEPS = %w[start finish deliver reject].freeze

  def self.call(story, step:, actor:, reason: "", now: Time.current)
    today = now.in_time_zone.to_date
    change(story, actor:, now:) do |facts|
      case step
      when "start" then StoryRules.start(facts)
      when "finish" then StoryRules.finish(facts, actor:, today:)
      when "deliver" then StoryRules.deliver(facts)
      when "reject" then StoryRules.reject(facts, reason:)
      else Refusal.new(:unknown_step)
      end
    end
  end
end
