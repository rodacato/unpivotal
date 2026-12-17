module Stories
  module UseCases
    # The image leaves the story with its bytes. Its event keeps only its name, so it cannot be undone.
    class RemoveImage < UseCase
      def call(id, actor:)
        answer(store.remove_image(id, actor:, now: clock.now))
      end
    end
  end
end
