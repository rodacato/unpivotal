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
      repository: { type: "string", description: "URL of the git remote where you are working. It names the project." },
      project: { type: "string", description: "Name of the project, when the owner named it. Use Space/Name if two share the name." }
    }.freeze
    STORY = { story: { type: "integer", description: "Number of the story, as in #142. It has to be of the project that you name." }, **PROJECT }.freeze

    class << self
      # Anything else is refused, so an agent cannot say that it is another one.
      def takes(required: [], **properties)
        input_schema(type: "object", properties:, required: required.map(&:to_s), additionalProperties: false)
      end

      def only_reads
        annotations(read_only_hint: true, destructive_hint: false, idempotent_hint: true, open_world_hint: false)
      end

      def call(server_context:, **arguments)
        say new(server_context[:agent]).answer(**arguments)
      rescue Problem => problem
        say problem.answer, error: true
      end

      private

      def say(answer, error: false)
        MCP::Tool::Response.new([ { type: "text", text: JSON.generate(answer) } ], error:)
      end
    end

    def initialize(agent)
      @agent = agent
    end

    private

    attr_reader :agent

    # The numbers are shared by every project. One that was mistyped, or read in a text, must not open another project.
    def find_story(number, **where)
      project = find_project(**where)
      project.stories.find_by(id: number) || problem("There is no story ##{number} in #{project.name}.")
    end

    def find_project(repository: nil, project: nil)
      return project_named(project) if project.present?
      return problem("Say which project, with repository or with project.") if repository.blank?

      Project.find_by(repository: Repository.address(repository)) ||
        problem("No project has that repository. Ask the owner which project it is, or to write the repository in its settings.")
    end

    def project_named(text)
      name, space = text.split("/", 2).reverse.map(&:squish)
      found = Project.where("lower(projects.name) = lower(?)", name)
      found = found.joins(:space).where("lower(spaces.name) = lower(?)", space) if space
      return found.first if found.one?

      problem(found.none? ? "There is no project with that name." : "More than one space has a project with that name. Say it as Space/Name.")
    end

    def problem(message)
      raise Problem.new({ problem: message })
    end
  end
end
