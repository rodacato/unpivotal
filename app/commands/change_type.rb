class ChangeType
  extend RecordsStories

  def self.call(story, type:, actor:, points: nil, now: Time.current)
    change(story, actor:, now:) { |facts| Stories::Domain::Rules.change_type(facts, type:, points:) }
  end
end
