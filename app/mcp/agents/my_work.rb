module Agents
  # For a panel outside the app that shows the work of the owner. It is the only tool that reads several projects at once,
  # so only a token that does nothing but read has it (ADR 0005).
  class MyWork < Tool
    IN_PROGRESS = %w[started finished delivered rejected].freeze
    LISTS = %w[current backlog icebox].freeze

    description "The stories in progress or blocked, of every project that the token reaches, each with its project and the address " \
                "of its page. It is for showing the owner their work in one place. To work in one project, use context."
    takes
    only_reads

    def answer
      { stories: in_plan_order.map { |story| card(story) } }
    end

    private

    def card(story)
      project = story.project
      Card.brief(story, token:).merge(project: project.name, space: project.space.name, url: address_of(story))
    end

    def address_of(story)
      Rails.application.routes.url_helpers.project_story_page_url(story.project_id, story.number, host: address)
    end

    def in_plan_order
      stories.sort_by { |story| [ story.project.space_id, story.project.name.downcase, LISTS.index(story.list), story.position, story.id ] }
    end

    def stories
      open = Story.kept.where(project_id: projects).where.not(state: "accepted")
      open.where(state: IN_PROGRESS).or(open.where(id: Blocker.blocking_now.select(:story_id)))
          .includes(:labels, :epic, project: :space, blockers: { blocking_story: :project })
    end

    # A paused project leaves it, as it leaves My work (rule 13).
    def projects = token.projects.includes(:pauses).reject(&:paused?)
  end
end
