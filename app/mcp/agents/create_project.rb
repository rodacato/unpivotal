module Agents
  # It asks for the words of the owner as every decision does, but the history is of stories, so nothing keeps them.
  class CreateProject < WritingTool
    description "Creates a project in a space that already exists, only when the owner asked for it. Ask for the name and the space if they did not say them."
    takes_order(
      required: %i[name space],
      name: { type: "string" },
      space: { type: "string", description: "Name of the space, as the owner said it." },
      repository: PROJECT[:repository],
      starting_velocity: { type: "integer", minimum: 1, maximum: 100, description: "Points for each week until three have closed. It is 5 when you say nothing." }
    )
    annotations(read_only_hint: false, destructive_hint: false, idempotent_hint: false, open_world_hint: false)

    private

    def change(name:, space:, repository: nil, starting_velocity: 5)
      problem("This token reaches one project, so it creates none.") if token.project_id
      # A repository is unique in the whole board, so writing one would tell whether a project outside the scope has it.
      problem("Only a token of the whole board writes a repository. Create it without one; the owner can add it.") if repository && !token.whole_board?
      space = token.spaces.find_by("lower(name) = lower(?)", space.squish) || problem("There is no space with that name. Ask the owner: only they create one.")
      project = space.projects.new(name:, starting_velocity:, began_on: Date.current)
      project.repositories.build(address: repository) if repository.present?
      problem(project.errors.full_messages.join(" ")) unless project.save

      { project: project.name, space: space.name, repositories: project.repositories.map(&:address).presence }.compact
    end
  end
end
