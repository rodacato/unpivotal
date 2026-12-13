class ArchiveStory
  extend RecordsStories

  def self.call(story, actor:, now: Time.current)
    change(story, actor:, now:) { |facts| StoryRules.archive(facts) }
  end
end
