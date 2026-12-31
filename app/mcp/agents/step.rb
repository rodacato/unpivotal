module Agents
  # One step of one story that an agent takes on its own. Deliver takes several, Reject needs the words of the owner, and only the owner accepts.
  class Step < WritingTool
    class << self
      attr_reader :use_case

      def runs(use_case)
        @use_case = use_case
        takes(required: %i[story], **Tool::STORY)
        only_adds
      end
    end

    private

    def change(story:, **where)
      story = find_story(story, **where)
      outcome(self.class.use_case.new.call(story.id, actor:), story:)
    end
  end
end
