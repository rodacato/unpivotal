module Importing
  module Adapters
    # Receives the import in this same app. The stories enter through the use cases of Stories, with all their rules.
    class Unpivotal
      include Ports::Tracker
      include Dry::Monads[:result]

      ACTOR = "import"
      STEPS = { "start" => Stories::UseCases::Start, "finish" => Stories::UseCases::Finish, "deliver" => Stories::UseCases::Deliver }.freeze

      def all_or_nothing(&block)
        ActiveRecord::Base.transaction(&block)
      end

      def add_project(name:, space:, starting_velocity:)
        space = Space.named(space)
        return refused(:project_is_wrong, problems: space.errors.full_messages) if space.errors.any?

        project = space.projects.create(name:, starting_velocity:, began_on: Date.current)
        project.persisted? ? Success(project.id) : refused(:project_is_wrong, problems: project.errors.full_messages)
      end

      def add_story(project_id, item, panel:, steps: [])
        created = Stories::UseCases::Create.new.call(project_id, title: item.title, description: item.description, type: item.type, panel:, actor: ACTOR)
        steps.reduce(created) { |result, step| result.bind { |event| STEPS.fetch(step).new.call(event.story_id, actor: ACTOR) } }
             .or { |refusal| refused(:story_is_wrong, title: item.title, why: refusal.reason) }
      end

      private

      def refused(reason, **details)
        Failure(Domain::Refusal.new(reason:, details:))
      end
    end
  end
end
