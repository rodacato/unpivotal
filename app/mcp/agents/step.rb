module Agents
  # One step of a story towards Delivered. Accept and Reject are of the owner.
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

    def change(story:)
      story = find_story(story)
      outcome(self.class.use_case.new.call(story.id, actor:), story:)
    end
  end
end
