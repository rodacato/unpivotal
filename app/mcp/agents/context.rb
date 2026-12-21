module Agents
  # Everything an agent needs before it starts, of one project and of no other.
  class Context < Tool
    NOTES = 3
    NEXT = 5
    LESSONS = 30

    description "Start here. What is being done in one project: its current stories in order, the notes of those in progress, " \
                "what is blocked, what comes next, its lessons and its preferences. Give the repository where you work, or the name of the project."
    takes(**PROJECT)
    only_reads

    def answer(**where)
      project = project_or_who_asks(**where)
      stories = project.stories.kept.where.not(state: "accepted").includes(:labels, :epic, blockers: { blocking_story: :project }).in_order
      current, backlog = %w[current backlog].map { |list| stories.where(list:).to_a }
      {
        project: { name: project.name, space: project.space.name, repositories: project.repositories.map(&:address).presence, paused: (true if project.paused?) }.compact,
        preferences: project.preferences,
        you:,
        lessons: lessons_of(project),
        current: with_progress(current),
        next_in_backlog: backlog.first(NEXT).map { |story| Card.brief(story, token:) },
        more_in_backlog: [ backlog.size - NEXT, 0 ].max,
        instructions: Server.instructions_of(token)
      }
    end

    private

    # The guide tells the owner to ask a new session which agent it entered as, also where no project is found.
    def project_or_who_asks(**where)
      find_project(**where)
    rescue Problem => refused
      raise Problem.new(refused.answer.merge(you:))
    end

    def you = { agent: agent.handle, name: agent.name, role: agent.role, reach: reach, can: (limits unless token.works?) }.compact

    def limits
      *others, last = [ "read", ("leave notes" if token.leaves_notes?), ("report bugs into the Icebox" if token.reports_bugs?) ].compact
      "only #{others.empty? ? last : "#{others.join(", ")} and #{last}"}"
    end

    def reach
      return "the whole board" if token.whole_board?

      token.project ? "only the project #{token.project.name}" : "only the space #{token.space.name}"
    end

    def with_progress(stories)
      working_on = Journal::Queries::WorkingOn.of(stories.map(&:id))
      stories.map do |story|
        next Card.brief(story, token:) if story.state == "unstarted"

        Card.brief(story, token:).merge(in_progress_by: Card.name(working_on[story.id]), latest_notes: Card.notes(story.notes.first(NOTES), of: story)).compact
      end
    end

    def lessons_of(project)
      Note.lessons.joins(:story).includes(:story).where(stories: { project_id: project.id }).limit(LESSONS).map { |note| { story: note.story.number, text: note.body } }
    end
  end
end
