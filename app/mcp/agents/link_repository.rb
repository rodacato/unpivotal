module Agents
  # Like creating a project, it asks for the words of the owner, but the history is of stories, so nothing keeps them.
  class LinkRepository < WritingTool
    description "Writes the repository where you work in the settings of a project that already exists, only when the owner asked for it. " \
                "From then on, context finds the project by its repository."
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
      found.with_lock { link(found, address) }
      { project: found.name, space: found.space.name, repository: found.repository }
    rescue ActiveRecord::RecordNotUnique
      problem("Another project took that repository at the same moment.")
    end

    # Under the lock of the row, so two links at the same moment cannot both find it empty.
    def link(found, address)
      problem("#{found.name} already has the repository #{found.repository}. Ask the owner to change it in its settings.") if found.repository.present?
      problem(found.errors.full_messages.join(" ")) unless found.update(repository: address)
    end
  end
end
