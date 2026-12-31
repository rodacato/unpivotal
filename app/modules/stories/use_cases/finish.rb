module Stories
  module UseCases
    # A chore has nothing to deploy, so this also accepts it for the owner, and delivers it for an agent.
    class Finish < UseCase
      def call(id, actor:, despite_open_tasks: false)
        now = clock.now
        answer(store.change_story(id, actor:, now:) do |story|
          Domain::Rules.finish(story, actor:, today: now.to_date, open_tasks: store.open_tasks(id), despite_open_tasks:)
        end)
      end
    end
  end
end
