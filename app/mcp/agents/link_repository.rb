module Agents
  # Like creating a project, it asks for the words of the owner, but the history is of stories, so nothing keeps them.
  class LinkRepository < WritingTool
    description "Adds the repository where you work to the settings of a project that already exists, only when the owner asked for it. " \
                "A project can have several. From then on, context finds the project by this one too. It takes none away."
    takes_order(
      required: %i[project repository],
      project: PROJECT[:project],
      repository: PROJECT[:repository]
    )
    decides

    private

    def change(project:, repository:)
      # A repository is unique in the whole board, so linking one would tell whether a project outside the scope has it.
      problem("Only a token of the whole board links a repository. Ask the owner to write it in the settings of the project.") unless token.whole_board?
      address = Repository.address(repository) || problem("That is not the address of a repository. Give the URL of the git remote.")
      found = project_named(project)
      add(found, address) unless found.repositories.exists?(address:)
      { project: found.name, space: found.space.name, repositories: found.repositories.pluck(:address) }
    rescue ActiveRecord::RecordNotUnique
      problem("Another project took that repository at the same moment.")
    end

    def add(found, address)
      added = found.repositories.create(address:)
      problem(added.errors.full_messages.join(" ")) unless added.persisted?
    end
  end
end
