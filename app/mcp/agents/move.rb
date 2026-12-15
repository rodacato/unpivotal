module Agents
  class Move < WritingTool
    PLACES = { "top" => :top, "end" => :end }.freeze

    description "Puts a story in another list or another place, only when the owner asked for it. The order is the only priority, " \
                "and it is of the owner. One in progress that leaves Current goes back to Unstarted."
    takes_order(
      required: %i[story list],
      **STORY,
      list: { type: "string", enum: Stories::Domain::Facts::LISTS },
      place: { type: "string", enum: PLACES.keys, description: "Where in the list. It is the end when you say nothing." },
      after: { type: "integer", description: "Number of the story that goes just before it, instead of place." },
      points: { type: "integer", enum: Stories::Domain::Facts::ESTIMATES, description: "For a feature without points that enters the plan." }
    )
    decides

    private

    def change(story:, list:, place: "end", after: nil, points: nil, **where)
      story = find_story(story, **where)
      place = after ? story_numbered(after, project: story.project).id : PLACES.fetch(place)
      outcome(UseCases::Move.new.call(story.id, to: list, place:, points:, actor:), story:)
    end
  end
end
