class CreateStory
  extend RecordsStories

  def self.call(project, title:, panel:, actor:, type: "feature", points: nil, description: "", now: Time.current)
    project.with_lock do
      change = Stories::Domain::Rules.create(title:, type:, panel:, points:)
      next change if change.is_a?(Stories::Domain::Refusal)

      story = project.stories.create!(title: title.squish, description: plain(description), created_at: now, **columns_from(change.story, archived_at: nil))
      put(story, change.place)
      after = change.story.to_h.slice(:type, :list, :estimate)
      record(story, "created", { after:, place: { after: previous_in_list(story) } }, actor:, now:)
    end
  end
end
