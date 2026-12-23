module Agents
  class Search < Tool
    description "Finds the stories of one project that hold every word, in the title, the description, a note, a task or a label. " \
                "Capitals and accents do not matter. label:payments, or label:\"with spaces\", keeps only the stories with " \
                "that label, and epic:payments those of that epic. etiqueta: works as label:. Use it before creating a story."
    takes(required: %i[text], text: { type: "string", description: "Words to find, or the number of a story." }, **PROJECT)
    only_reads

    def answer(text:, **where)
      found = ::Search.new(text, within: find_project(**where).stories)
      { stories: found.stories.map { |story| Card.brief(story, token:) }, there_are_more: (true if found.cut?) }.compact
    end
  end
end
