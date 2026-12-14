module Agents
  # The history is of stories, so nothing keeps who created a project.
  class CreateProject < Tool
    description "Creates a project in a space that already exists, only when the owner asked for it. Ask for the name and the space if they did not say them."
    takes(
      required: %i[name space],
      name: { type: "string" },
      space: { type: "string", description: "Name of the space, as the owner said it." },
      repository: PROJECT[:repository],
      starting_velocity: { type: "integer", minimum: 1, maximum: 100, description: "Points for each week until three have closed. It is 5 when you say nothing." }
    )
    annotations(read_only_hint: false, destructive_hint: false, idempotent_hint: false, open_world_hint: false)

    def answer(name:, space:, repository: nil, starting_velocity: 5)
      space = Space.find_by("lower(name) = lower(?)", space.squish) || problem("There is no space with that name. Ask the owner: only they create one.")
      project = space.projects.create(name:, repository:, starting_velocity:, began_on: Date.current)
      problem(project.errors.full_messages.join(" ")) unless project.persisted?

      { project: project.name, space: space.name, repository: project.repository }.compact
    end
  end
end
