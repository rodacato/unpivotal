module Agents
  class ReadImage < Tool
    description "One image of a story, to look at: a sketch, a screenshot of a bug. read_story lists them by number. " \
                "Read one only when the story needs it, one at a time: what you read reaches whoever runs your model."
    takes(required: %i[story image], image: { type: "integer", description: "Number of the image in its story, as read_story lists it." }, **STORY)
    only_reads

    def answer(story:, image:, **where)
      found = find_story(story, **where)
      picked = Card.images(found)[image - 1] if image.positive?
      problem("Story ##{found.number} has no image #{image}.") unless picked

      bytes = Image.where(id: picked.id).pick(:data)
      Picture.new(data: bytes, content_type: picked.content_type, about: { story: found.number, image:, name: picked.filename })
    end
  end
end
