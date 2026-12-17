module Agents
  class ReadImage < Tool
    description "One image of a story, to look at: a sketch, a screenshot of a bug. read_story lists them by number. " \
                "Read one only when the story needs it, one at a time: what you read reaches whoever runs your model."
    takes(required: %i[story image], image: { type: "integer", description: "Number of the image in its story, as read_story lists it." }, **STORY)
    only_reads

    # A model takes an image of up to 5 MB once it is written in base64, which is a third larger than its bytes.
    LARGEST = 3_750_000

    def answer(story:, image:, **where)
      found = find_story(story, **where)
      picked = Card.images(found)[image - 1] if image.positive?
      problem("Story ##{found.number} has no image #{image}.") unless picked
      problem("Image #{image} is too large for a model to look at. Ask the owner what it shows.") if picked.byte_size > LARGEST

      # Removed in the moment between listing it and reading it, it is as missing as one that never was.
      bytes = Image.where(id: picked.id).pick(:data) || problem("Story ##{found.number} has no image #{image}.")
      Picture.new(data: bytes, content_type: picked.content_type, about: { story: found.number, image:, name: picked.filename })
    end
  end
end
