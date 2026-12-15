module Agents
  class EditStory < WritingTool
    description "Replaces the title or the description of a story. Read the story first: it overwrites the whole text, " \
                "and it is refused if somebody changed it since."
    takes(
      required: %i[story text_version],
      **STORY,
      text_version: { type: "string", description: "The text_version that read_story gave you." },
      title: { type: "string" },
      description: { type: "string", description: "The whole new description, not only what changes." }
    )
    annotations(read_only_hint: false, destructive_hint: true, idempotent_hint: true, open_world_hint: false)

    private

    def change(story:, text_version:, title: nil, description: nil, **where)
      texts = { title:, description: }.compact
      problem("Say the new title or the new description.") if texts.empty?
      story = find_story(story, **where)
      saved = story.slice(:title, :description).symbolize_keys
      raise Problem.new(refused(changed_elsewhere)) unless text_version == Card.text_version(story)

      save_all(story, texts, saved)
      Card.brief(story, token:).merge(text_version: Card.text_version(story))
    end

    # Both texts or none. A refusal of the second one takes back the first.
    def save_all(story, texts, saved)
      Story.transaction do
        texts.each { |field, text| outcome(UseCases::EditText.new.call(story.id, field: field.to_s, text:, was: saved[field], actor:), story:) }
      end
    rescue Problem => problem
      raise Problem.new(problem.answer.merge(now: Card.brief(story.reload, token:)))
    end

    def changed_elsewhere = Stories::Domain::Refusal.new(:changed_elsewhere)
  end
end
