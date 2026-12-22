module Stories
  module UseCases
    # Adds a story from one of the panels, which decides its place.
    class Create < UseCase
      def call(project_id, title:, panel:, actor:, type: "feature", points: nil, description: "")
        change = Domain::Rules.create(title:, type:, panel:, points:, description:)
        return answer(change) if change.is_a?(Domain::Refusal)

        title, description = Domain::Texts.one_line(title), Domain::Texts.plain(description)
        answer(store.add_story(project_id, change, title:, description:, actor:, now: clock.now))
      end
    end
  end
end
