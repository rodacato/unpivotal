module Stories
  module UseCases
    # Gives a story a label of its project, which starts to exist if no story had it. Labelling is not progress.
    class AddLabel < UseCase
      def call(story_id, text:, actor:)
        name = Domain::Labels.name(text)
        return answer(name) if name.is_a?(Domain::Refusal)

        answer(store.add_label(story_id, name, actor:, now: clock.now))
      end
    end
  end
end
