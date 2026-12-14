module Journal
  module Domain
    # An event as the journal reads it. on is the owner's local date.
    Fact = Data.define(:story_id, :kind, :actor, :on, :id)
  end
end
