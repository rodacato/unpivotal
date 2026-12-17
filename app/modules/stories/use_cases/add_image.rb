module Stories
  module UseCases
    class AddImage < UseCase
      def call(story_id, filename:, data:, actor:)
        image = Domain::Images.image(filename:, data:)
        return answer(image) if image.is_a?(Domain::Refusal)

        answer(store.add_image(story_id, image, actor:, now: clock.now))
      end
    end
  end
end
