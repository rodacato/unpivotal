module Agents
  class ListEpics < Tool
    description "The epics of a project in their order, with how many points of each are accepted, in progress and planned, and how " \
                "many ideas it has in the Icebox. To read the stories of one, give its stories_with to search as the text."
    takes(**PROJECT)
    only_reads

    def answer(**where)
      { epics: Board.new(find_project(**where), today: Date.current).epics.map { |summary| line(summary) } }
    end

    private

    def line(summary)
      {
        epic: summary.epic.name, stories_with: ::Search.for_epic(summary.epic.name), description: summary.epic.description.presence,
        points: { accepted: summary.accepted, in_progress: summary.in_progress, planned: summary.planned },
        ideas_in_icebox: summary.ideas, would_end_on: summary.ends_on&.iso8601
      }.compact
    end
  end
end
