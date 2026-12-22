module Stories
  module Domain
    # What the rules need to know about a story.
    Facts = Data.define(:id, :type, :state, :list, :estimate, :rejection_reason, :accepted_on, :archived, :blocked, :release_on, :epic_id,
                        :pull_request) do
      def initialize(id:, type: "feature", state: "unstarted", list: "backlog", estimate: nil,
                     rejection_reason: nil, accepted_on: nil, archived: false, blocked: false, release_on: nil, epic_id: nil,
                     pull_request: nil)
        super
      end

      def points = estimate || 0
      def feature? = type == "feature"
      def chore? = type == "chore"
      def release? = type == "release"
      def unstarted? = state == "unstarted"
      def accepted? = state == "accepted"
      def in_progress? = !unstarted? && !accepted?
      def icebox? = list == "icebox"
      def unestimated? = feature? && estimate.nil?
    end

    Facts::TYPES = %w[feature bug chore release].freeze
    Facts::STATES = %w[unstarted started finished delivered accepted].freeze
    Facts::LISTS = %w[icebox current backlog].freeze
    Facts::ESTIMATES = [ 1, 2, 3, 5, 8 ].freeze
  end
end
