module Agents
  class ListStories < Tool
    PAGE = 100

    description "The stories of one list of a project, in their order, without the archived nor the accepted ones. " \
                "Use it to review a whole list. To find one story, search is better."
    takes(
      required: %i[list],
      list: { type: "string", enum: %w[current backlog icebox] },
      skip: { type: "integer", minimum: 0, description: "How many to skip, to read the next page when there_are_more." },
      **PROJECT
    )
    only_reads

    def answer(list:, skip: 0, **where)
      stories = find_project(**where).stories.kept.where(list:).where.not(state: "accepted").includes(:labels, :epic, blockers: { blocking_story: :project }).in_order.offset(skip).limit(PAGE + 1).to_a
      { stories: stories.first(PAGE).map { |story| Card.brief(story, token:) }, there_are_more: (true if stories.size > PAGE) }.compact
    end
  end
end
