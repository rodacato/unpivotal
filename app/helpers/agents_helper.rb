module AgentsHelper
  # Whether an agent can enter, and when it last did.
  def agent_access(agent)
    return "apagado" unless agent.on?

    live = agent.tokens.select(&:live?)
    return "sin token" if live.empty?

    last = live.filter_map(&:last_used_at).max
    last ? "último uso: #{moment(last)}" : "sin usar"
  end
end
