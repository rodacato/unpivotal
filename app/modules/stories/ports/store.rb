# What a use case needs from the place where stories are kept. Every adapter passes spec/support/a_story_store.rb.
module Stories::Ports::Store
  # Gives the rule the story as it is now. Saves the Change that it returns, together with its event, and answers
  # with the event. A Refusal saves nothing and comes back as it is.
  def change_story(id, actor:, now:, &rule)
    raise NotImplementedError
  end
end
