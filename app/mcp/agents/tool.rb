module Agents
  # One thing that an agent can ask for. A subclass says what it takes and answers with plain values.
  class Tool < MCP::Tool
    # What the agent has to know to correct itself.
    class Problem < StandardError
      attr_reader :answer

      def initialize(answer)
        @answer = answer
        super("The agent has to correct something")
      end
    end

    PROJECT = {
      repository: { type: "string", description: "URL of the git remote where you are working, without any user or token in it. It names the project." },
      project: { type: "string", description: "Name of the project, when the owner named it. Use Space/Name if two share the name." }
    }.freeze
    STORY = { story: { type: "integer", description: "Number of the story, as in #142. It has to be of the project that you name." }, **PROJECT }.freeze

    # An answer that the model looks at instead of reading: the bytes of one image, and what it is.
    Picture = Data.define(:data, :content_type, :about)

    class << self
      # Anything else is refused, so an agent cannot say that it is another one.
      def takes(required: [], **properties)
        input_schema(type: "object", properties:, required: required.map(&:to_s), additionalProperties: false)
      end

      def only_reads
        annotations(read_only_hint: true, destructive_hint: false, idempotent_hint: true, open_world_hint: false)
      end

      def call(server_context:, **arguments)
        say new(server_context[:token], address: server_context[:address]).answer(**arguments)
      rescue Problem => problem
        say problem.answer, error: true
      end

      private

      def say(answer, error: false)
        return picture(answer) if answer.is_a?(Picture)

        MCP::Tool::Response.new([ { type: "text", text: JSON.generate(answer) } ], error:)
      end

      def picture(answer)
        MCP::Tool::Response.new([
          { type: "image", data: Base64.strict_encode64(answer.data), mimeType: answer.content_type },
          { type: "text", text: JSON.generate(answer.about) }
        ])
      end
    end

    # address is where the app was reached, as in https://unpivotal.example.com.
    def initialize(token, address: nil)
      @token = token
      @address = address
      @agent = token.agent
    end

    private

    attr_reader :token, :agent, :address

    # A story that the owner may want to open. The lists leave the address out, because they would repeat it on every line.
    def with_address(story) = Card.brief(story, token:).merge(url: address_of(story))

    def address_of(story)
      Rails.application.routes.url_helpers.project_story_page_url(story.project_id, story.number, host: address)
    end

    # A number is read only in the project named (ADR 0006), so it never opens a story of another project.
    def find_story(number, **where)
      story_numbered(number, project: find_project(**where))
    end

    def story_numbered(number, project:)
      project.stories.find_by(number:) || problem("There is no story ##{number} in #{project.name}.")
    end

    def find_project(repository: nil, project: nil)
      return project_named(project) if project.present?
      return problem("Say which project, with repository or with project.") if repository.blank?

      # An address that is empty after normalizing would match every project without a repository.
      address = Repository.address(repository) || problem("That is not the address of a repository. Give the URL of the git remote.")
      found = token.scope.joins(:repositories).find_by(project_repositories: { address: })
      return unless_archived(found) if found

      raise Problem.new(outside(address)) unless token.whole_board?

      raise Problem.new(token.works? ? without_project(address) : not_linked(address))
    end

    # The server cannot look at the repository, so the agent looks, and the owner chooses. Other projects are not listed,
    # so that one repository does not show what is in another space.
    def without_project(address)
      {
        problem: "No project has the repository #{address}.",
        before_you_ask: "Look in the repository for a plan: a GitHub Project of it, open issues, or a file of pending work such as TODO.md. " \
                        "Leave the board and that plan as they are until the owner chooses. You may do the task meanwhile.",
        ask_the_owner: "In one question, with every option below that applies. They may have a project for it under another name, or it may be one more repository of a project, so ask before you offer to create one.",
        offer_the_owner: [
          "Link it to a project that already exists, if they name it: link_repository.",
          "Create a project for it, asking for its name and space: create_project with this repository.",
          "If it has a GitHub Project, it can become a new project. Export it with the command that the page Importar (/imports/new) shows, into a file outside the repository, and tell the owner where it is: only they import it. Then link_repository.",
          "Bring the pending items that they choose into the Icebox of its project, with create_story. Never all of them without asking: such a list is often out of date.",
          "Go on without the board, and do not ask again in this session."
        ]
      }
    end

    # A token of one space or one project says nothing of what is outside it, not even whether it exists.
    def outside(address)
      {
        problem: "No project that this token reaches has the repository #{address}.",
        offer_the_owner: [ "Go on without the board in this session. If this repository should be on it, the owner gives you a token that reaches it." ]
      }
    end

    # A token of only notes could do nothing of what without_project offers, so only the owner can.
    def not_linked(address)
      {
        problem: "No project has the repository #{address}.",
        offer_the_owner: [ "Add it themselves in the settings of its project, in Repositorios.", "Name the project, and you read it by its name.", "Go on without the board in this session." ]
      }
    end

    def project_named(text)
      found = token.scope.joins(:space).where("lower(:text) IN (lower(projects.name), lower(spaces.name || '/' || projects.name))", text: text.squish).to_a
      return unless_archived(found.first) if found.one?

      problem(found.none? ? "There is no project with that name." : "More than one space has a project with that name. Say it as Space/Name.")
    end

    def unless_archived(project)
      return project unless project.archived?

      problem("#{project.name} is archived, so nothing is read or written in it. Only the owner restores it, in the settings of the account. Go on without the board.")
    end

    def problem(message)
      raise Problem.new({ problem: message })
    end
  end
end
