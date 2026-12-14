module Agents
  # A step that only the owner decides. The agent takes it for them, with their words.
  class Decision < WritingTool
    class << self
      attr_reader :use_case

      def runs(use_case, required: [], **properties)
        @use_case = use_case
        takes_order(required: [ :story, *required ], **Tool::STORY, **properties)
        decides
      end
    end

    private

    def change(story:, repository: nil, project: nil, **details)
      story = find_story(story, repository:, project:)
      outcome(self.class.use_case.new.call(story.id, actor:, **details), story:)
    end
  end
end
