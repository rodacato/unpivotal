module Agents
  class ReadStory < Tool
    description "One story whole: its description, its tasks, all its notes with who wrote them, what it waits for, and its images " \
                "by number, which read_image shows, and the address of its page. Its text_version is needed to edit it."
    takes(required: %i[story], **STORY)
    only_reads

    def answer(story:, **where)
      story = find_story(story, **where)
      Card.whole(story, token:).merge(url: address_of(story))
    end
  end
end
