class EstimateStory
  extend RecordsStories

  def self.call(story, points:, actor:, now: Time.current)
    change(story, actor:, now:) { |facts| Stories::Domain::Rules.estimate(facts, points:) }
  end
end
