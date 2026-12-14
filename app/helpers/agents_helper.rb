module AgentsHelper
  # How an agent is named where something was done. The owner needs no name on their own board.
  def agent_name(actor)
    return unless actor&.agent?

    [ actor.name, (t("agents.roles.#{actor.role}") if actor.role) ].compact.join(" · ")
  end

  # Who wrote a note, when it was an agent, and who corrected it when it was somebody else.
  def signature(signed)
    return if signed.nil?

    corrected = signed.corrected && "corregida por #{signed.corrected.owner? ? "ti" : signed.corrected.name}"
    [ agent_name(signed.wrote), corrected ].compact.join(", ").presence
  end

  # Whether an agent can enter, and when it last did.
  def agent_access(agent)
    return "apagado" unless agent.on?

    live = agent.tokens.select(&:live?)
    return "sin token" if live.empty?

    last = live.filter_map(&:last_used_at).max
    last ? "último uso: #{moment(last)}" : "sin usar"
  end
end
