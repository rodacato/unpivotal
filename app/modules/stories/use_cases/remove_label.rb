module Stories
  module UseCases
    # Takes a label from a story. When no story of the project has it any more, the label goes too.
    class RemoveLabel < UseCase
      def call(story_id, text:, actor:)
        name = Domain::Labels.name(text)
        return answer(name) if name.is_a?(Domain::Refusal)

        answer(store.remove_label(story_id, name, actor:, now: clock.now))
      end
    end
  end
end
