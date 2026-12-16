module Agents
  class ReadStory < Tool
    description "One story whole: its description, its tasks, all its notes with who wrote them, and what it waits for. " \
                "Its text_version is needed to edit it."
    takes(required: %i[story], **STORY)
    only_reads

    def answer(story:, **where)
      Card.whole(find_story(story, **where), token:)
    end
  end
end
