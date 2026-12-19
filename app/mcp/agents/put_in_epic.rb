module Agents
  class PutInEpic < WritingTool
    description "Puts a story in an epic that its project already has, or takes it out of that epic with remove. A story is in one " \
                "epic at most, so it leaves the one that it had. list_epics gives the names. One that is accepted or rejected needs the owner to ask, " \
                "and order has their words. It is not progress."
    takes(
      required: %i[story epic],
      **STORY,
      epic: { type: "string", description: "The whole name of the epic, as list_epics gives it." },
      remove: { type: "boolean", description: "true to take the story out of that epic." },
      **ORDER
    )
    only_adds

    private

    def change(story:, epic:, remove: false, **where)
      story = find_story(story, **where)
      epic = epic_named(epic, project: story.project)
      change = remove ? { epic_id: nil, leaving: epic.id } : { epic_id: epic.id }
      outcome(UseCases::ChangeEpic.new.call(story.id, **change, actor:), story:)
    end

    def epic_named(name, project:)
      project.epics.find_by("lower(name) = lower(?)", name.squish) ||
        problem("#{project.name} has no epic with that name. See them with list_epics. Only the owner decides that there is a new one.")
    end
  end
end
