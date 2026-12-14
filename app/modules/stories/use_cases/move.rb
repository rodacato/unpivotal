module Stories
  module UseCases
    # Moves a story to a place of one of the lists: :top, :end, or after another story.
    class Move < UseCase
      def call(id, to:, place:, actor:, points: nil)
        answer(store.change_story(id, actor:, now: clock.now) { |story, lists| Domain::Rules.move(story, to:, place:, lists:, points:) })
      end
    end
  end
end
