require "rails_helper"

RSpec.describe Journal::Queries::DoneIn do
  let(:project) { create_project }
  let(:thursday) { BoardHelper::THURSDAY }

  def day(date) = described_class.new.summary(Journal::Domain::Period.day(date))

  it "tells no step that was undone after the link to the pull request was saved" do
    { "finished" => %w[start finish], "accepted" => %w[start finish deliver accept], "rejected" => %w[start finish deliver reject] }.each do |undone, steps|
      story = take(add_story(project, undone), *steps)
      run(:LinkPullRequest, story.id, url: "https://example.com/pr/1", now: thursday + 1.hour).value!
      run(:Undo, story.events.where(kind: undone).last.id, now: thursday + 2.hours).value!

      expect(day(thursday.to_date).progressed.fetch(story.id)).not_to include(undone)
    end
  end
end
