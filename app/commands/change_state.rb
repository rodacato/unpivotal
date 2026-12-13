# Takes a story one step along its path, or back with a Reject. Accept is a use case of Stories.
class ChangeState
  extend RecordsStories

  STEPS = %w[start finish deliver reject].freeze

  def self.call(story, step:, actor:, reason: "", now: Time.current)
    today = now.in_time_zone.to_date
    change(story, actor:, now:) do |facts|
      case step
      when "start" then Stories::Domain::Rules.start(facts)
      when "finish" then Stories::Domain::Rules.finish(facts, actor:, today:)
      when "deliver" then Stories::Domain::Rules.deliver(facts)
      when "reject" then Stories::Domain::Rules.reject(facts, reason:)
      else Stories::Domain::Refusal.new(:unknown_step)
      end
    end
  end
end
