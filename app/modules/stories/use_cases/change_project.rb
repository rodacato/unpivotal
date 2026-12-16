module Stories
  module UseCases
    # Takes a story to another project of its space (rule 10).
    class ChangeProject < UseCase
      def call(id, project_id:, actor:)
        answer(store.change_project(id, project_id:, actor:, now: clock.now) { |story, _lists, from, to| Domain::Rules.change_project(story, from:, to:) })
      end
    end
  end
end
