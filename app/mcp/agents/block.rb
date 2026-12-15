module Agents
  class Block < WritingTool
    description "Says what a story waits for: a sentence, or another story of the same space. It cannot start until that ends. " \
                "A story blocker ends when that story is accepted or archived."
    takes(
      required: %i[story], **STORY,
      reason: { type: "string", maxLength: 250, description: "What it waits for, and from whom. Leave it out when it waits for a story." },
      blocked_by: { type: "integer", description: "Number of the story that it waits for, instead of a reason." },
      blocked_by_project: { type: "string", description: "Name of the project of that story, when it is another project of the same space." }
    )
    only_adds

    private

    def change(story:, reason: nil, blocked_by: nil, blocked_by_project: nil, **where)
      problem("Give either reason or blocked_by.") if reason.nil? == blocked_by.nil?
      problem("That reason names a story. Give its number in blocked_by, and its project in blocked_by_project if it is another one.") if reason && Stories::Domain::Rules.reference(reason)
      story = find_story(story, **where)
      return outcome(UseCases::Block.new.call(story.id, reason:, actor:), story:) if reason

      blocking = story_numbered(blocked_by, project: blocked_by_project ? project_named(blocked_by_project) : story.project)
      problem("A story can only wait for another of its own space.") if blocking.project.space_id != story.project.space_id
      outcome(UseCases::BlockBy.new.call(story.id, blocking_id: blocking.id, actor:), story:, words: { story: "#{blocking.project.name} ##{blocking.number}" })
    end
  end
end
