class RestoreStory
  extend RecordsStories

  def self.call(story, actor:, now: Time.current)
    change(story, actor:, now:) { |facts| StoryRules.restore(facts) }
  end
end
