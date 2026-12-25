module Importing
  module UseCases
    # Creates a project with everything that the preview showed, or nothing. Succeeds with the number of the project.
    class Import < UseCase
      def call(id, project:)
        board = yield board_of(id)
        plan = Domain::Plan.of(board.items)

        project_id = tracker.all_or_nothing do
          number = yield tracker.add_project(**project)
          plan.backlog.each { |item| yield tracker.add_story(number, item, panel: "backlog") }
          # Its steps send each one to the end of the group of its state.
          plan.current.each { |item| yield tracker.add_story(number, item, panel: "current", steps: Domain::Plan.steps_to(item)) }
          # Here each one goes on top, so the first of the list is the last to enter.
          plan.icebox.reverse_each { |item| yield tracker.add_story(number, item, panel: "icebox") }
          number
        end
        files.delete(id)
        Success(project_id)
      end
    end
  end
end
