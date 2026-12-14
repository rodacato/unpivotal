module Journal
  module Domain
    # What counts as having moved a story forward. Creating, estimating, ordering and importing do not.
    module Progress
      KINDS = %w[started finished delivered accepted rejected note_added].freeze
      BY = "owner"
    end
  end
end
