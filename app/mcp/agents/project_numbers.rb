module Agents
  # For a panel outside the app that shows how the project in view is going. An agent that works has no use for it, so
  # only a token that does nothing but read has it, as MyWork (ADR 0005).
  class ProjectNumbers < Tool
    description "How one project is going, for a panel that shows it to the owner: its velocity, the points of this week, since when each " \
                "delivered story waits for the owner, its mark and the address of its page. To work in the project, use context."
    takes(logo: { type: "boolean", description: "true to receive also the image of its logo, if it has one. logo_version says when it changed." }, **PROJECT)
    only_reads

    def answer(logo: false, **where)
      project = find_project(**where)
      numbers = numbers_of(project)
      image = project.logo if logo
      image ? Picture.new(data: image.data, content_type: image.content_type, about: numbers) : numbers
    end

    private

    def numbers_of(project)
      board = Board.new(project, today: Date.current)
      {
        project: { name: project.name, space: project.space.name, url: page_of(project), paused: (true if project.paused?) }.compact,
        mark: { letters: project.letters, color: ProjectMark::COLORS.fetch(project.color), logo_version: project.logo_version }.compact,
        iteration: iteration_of(board),
        points: points_of(board),
        waiting_for_the_owner: ReviewQueue.new(project.stories).delivered.map { |waiting| waiting_line(waiting) }
      }
    end

    def iteration_of(board)
      iteration = board.iteration(0)
      { number: iteration.number, starts_on: iteration.starts_on, ends_on: iteration.ends_on }
    end

    # Without a recent rhythm there is no velocity to measure the week against, as on the board.
    def points_of(board)
      week = board.current
      points = { accepted: week.accepted_points, open: week.open_points }
      return points unless board.forecast?

      velocity = board.velocity.points
      points.merge(velocity:, room: [ velocity - week.planned_points, 0 ].max)
    end

    def waiting_line(waiting)
      { story: waiting.story.number, since: waiting.since.iso8601, review: waiting.review&.review }.compact
    end

    def page_of(project) = Rails.application.routes.url_helpers.project_url(project, host: address)
  end
end
