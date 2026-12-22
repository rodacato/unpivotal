module Agents
  class LinkPullRequest < WritingTool
    description "Saves the link to the pull request of a story, which the owner opens from the story. A story has one: " \
                "a new link replaces the one it had. An empty url takes it away. The board keeps the link and never reads it."
    takes(
      required: %i[story url], **STORY,
      url: { type: "string", maxLength: Stories::Domain::Rules::LONGEST_LINK, description: "The whole http(s) address of the pull request, or an empty text to take it away." }
    )
    annotations(read_only_hint: false, destructive_hint: true, idempotent_hint: true, open_world_hint: false)

    private

    def change(story:, url:, **where)
      story = find_story(story, **where)
      outcome(UseCases::LinkPullRequest.new.call(story.id, url:, actor:), story:)
    end
  end
end
