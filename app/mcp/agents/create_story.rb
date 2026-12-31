module Agents
  class CreateStory < WritingTool
    description "Adds a story to a project. Search first, so there is no other like it. " \
                "A feature needs points to enter Current or the Backlog. A bug and a chore have none."
    takes(
      required: %i[title type list],
      **PROJECT,
      title: { type: "string", description: "What will be true when it is done, in one line and in the language of the preferences of the project." },
      type: { type: "string", enum: %w[feature bug chore], description: "feature: value for who uses it. bug: something that fails. chore: necessary work that nobody sees, with nothing to deploy." },
      list: { type: "string", enum: %w[icebox current backlog], description: "icebox: an idea with no place in the plan. backlog: after what is already planned. current: this week, only if the owner asked for it now." },
      points: { type: "integer", enum: Stories::Domain::Facts::ESTIMATES, description: "How large a feature is." },
      description: { type: "string", description: "What it does and how to know that it is ready." }
    )
    only_adds

    private

    def change(title:, type:, list:, points: nil, description: "", **where)
      # A token that only reports bugs leaves them where the owner decides what comes of them.
      problem("Your token only reports bugs, into the Icebox. Ask the owner for anything else.") unless token.works? || (type == "bug" && list == "icebox")

      project = find_project(**where)
      case UseCases::Create.new.call(project.id, title:, type:, panel: list, points:, description:, actor:)
      in Success(event) then with_address(event.story)
      in Failure(refusal) then raise Problem.new(refused(refusal))
      end
    end
  end
end
