module Stories
  module UseCases
    # An empty link takes the one saved away.
    class LinkPullRequest < UseCase
      def call(id, url:, actor:)
        text = url.to_s.strip
        link = text.empty? ? nil : text
        answer(store.change_story(id, actor:, now: clock.now) { |story| Domain::Rules.link_pull_request(story, url: link) })
      end
    end
  end
end
