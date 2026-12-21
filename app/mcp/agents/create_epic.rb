module Agents
  # Like creating a project, it asks for the words of the owner, but the history is of stories, so nothing keeps them.
  class CreateEpic < WritingTool
    description "Creates an epic in a project, after the ones that it has, only when the owner asked for it. Look at list_epics first, " \
                "so there is no other for the same. Then put_in_epic puts each story in it."
    takes_order(
      required: %i[name],
      name: { type: "string", description: "Up to 80 characters, without double quotes, in the language of the preferences of the project." },
      description: { type: "string", description: "What it is for, up to 2000 characters." },
      **PROJECT
    )
    annotations(read_only_hint: false, destructive_hint: false, idempotent_hint: false, open_world_hint: false)

    private

    def change(name:, description: "", **where)
      project = find_project(**where)
      epic = project.with_lock { project.epics.at_the_end(name:, description:).tap(&:save) }
      problem(epic.errors.full_messages.join(" ")) unless epic.persisted?

      { epic: epic.name, description: epic.description.presence, project: project.name }.compact
    end
  end
end
