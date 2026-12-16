module Agents
  class LabelStory < WritingTool
    description "Gives a story a label of its project, or takes one away with remove. A label is kept in small letters, up to 40 " \
                "characters, without commas, colons or quotes. Labelling is not progress."
    takes(
      required: %i[story label],
      **STORY,
      label: { type: "string", description: "The label, as in pagos or necesita diseño." },
      remove: { type: "boolean", description: "true to take the label away from the story." }
    )
    only_adds

    private

    def change(story:, label:, remove: false, **where)
      story = find_story(story, **where)
      use_case = remove ? UseCases::RemoveLabel : UseCases::AddLabel
      outcome(use_case.new.call(story.id, text: label, actor:), story:)
    end
  end
end
