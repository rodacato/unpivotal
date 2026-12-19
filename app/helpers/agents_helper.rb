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

  # What one token opens, as the list of tokens says it.
  def token_reach(token) = [ token_place(token), (t("agents.show.only_notes") if token.only_notes?) ].compact.join(", ")

  def token_place(token)
    return "todo el tablero" if token.whole_board?

    token.project ? "proyecto #{token.project.space.name} / #{token.project.name}" : "espacio #{token.space.name}"
  end

  # The whole board first, then each space, then each project under its space. A refused token keeps what was chosen.
  def reach_options(token = nil)
    chosen = ("space-#{token.space_id}" if token&.space_id) || ("project-#{token.project_id}" if token&.project_id) || ""
    spaces = Space.includes(:projects).order(:name)
    grouped_options_for_select(
      [ [ "Todo", [ [ "Todo el tablero", "" ] ] ],
        [ "Un espacio", spaces.map { |space| [ space.name, "space-#{space.id}" ] } ],
        [ "Un proyecto", spaces.flat_map { |space| space.projects.reject(&:archived?).sort_by(&:name).map { |project| [ "#{space.name} / #{project.name}", "project-#{project.id}" ] } } ] ],
      chosen
    )
  end

  # What a token can do. A refused one keeps what was chosen.
  def does_options(token = nil)
    options_for_select([ [ t("agents.show.does_everything"), "everything" ], [ t("agents.show.does_notes"), "notes" ] ], token&.only_notes? ? "notes" : "everything")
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
