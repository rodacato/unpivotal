module Journal
  module Domain
    # A story that could not move from one day until another. until is nil while it still cannot.
    Blocked = Data.define(:story_id, :from, :until) do
      # Whether the day ended with the story blocked.
      def at?(date)
        from <= date && (self.until.nil? || self.until > date)
      end
    end
  end
end
