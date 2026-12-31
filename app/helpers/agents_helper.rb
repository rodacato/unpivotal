module AgentsHelper
  # How an agent is named where something was done. The owner needs no name on their own board.
  def agent_name(actor)
    return unless actor&.agent?

    [ actor.name, (t("agents.roles.#{actor.role}") if actor.role) ].compact.join(" · ")
  end

  # Who wrote a note, when it was an agent, and who corrected it when it was somebody else.
  def signature(signed)
    return if signed.nil?

    corrected = signed.corrected && (signed.corrected.owner? ? t("agents.corrected_by_you") : t("agents.corrected_by", name: signed.corrected.name))
    [ agent_name(signed.wrote), corrected ].compact.join(", ").presence
  end

  # What one token opens, as the list of tokens says it.
  def token_reach(token) = [ token_place(token), token_can(token) ].compact.join(", ")

  # Nothing for a token that works stories, which is what an agent does.
  def token_can(token)
    return if token.works?

    t("agents.show.only", what: [ t("agents.show.can.read"), *(AgentToken::CAN & token.can).map { |can| t("agents.show.can.#{can}") } ].to_sentence)
  end

  def token_place(token)
    return t("agents.reach.whole_board") if token.whole_board?

    token.project ? t("agents.reach.project", space: token.project.space.name, project: token.project.name) : t("agents.reach.space", space: token.space.name)
  end

  # The whole board first, then each space, then each project under its space. A refused token keeps what was chosen.
  def reach_options(token = nil)
    chosen = ("space-#{token.space_id}" if token&.space_id) || ("project-#{token.project_id}" if token&.project_id) || ""
    spaces = Space.includes(:projects).order(:name)
    grouped_options_for_select(
      [ [ t("agents.reach_options.all"), [ [ t("agents.reach_options.whole_board"), "" ] ] ],
        [ t("agents.reach_options.a_space"), spaces.map { |space| [ space.name, "space-#{space.id}" ] } ],
        [ t("agents.reach_options.a_project"), spaces.flat_map { |space| space.projects.reject(&:archived?).sort_by(&:name).map { |project| [ "#{space.name} / #{project.name}", "project-#{project.id}" ] } } ] ],
      chosen
    )
  end

  # The live tokens of one space, as "Claude (MacBook)", which see a project only while it is there. Nil when there are none.
  def tokens_of_space(space)
    tokens = AgentToken.live.where(space:).includes(:agent).order(:id)
    tokens.map { |token| "#{token.agent.name} (#{token.computer})" }.to_sentence.presence
  end

  # What a new token can do, marked: work stories, as an agent does. A refused one keeps what was chosen.
  def can_marked?(token, can) = token ? token.can.include?(can) : can == "work"

  # Where the guide says to keep the token of an agent, so that two of them fit in one computer.
  def token_variable(agent) = "UNPIVOTAL_TOKEN_#{agent.handle.upcase.tr("-", "_")}"

  # It asks for the token without showing it, so that neither the command nor the history of the terminal has it.
  # It does not export it: a session of another agent in that terminal would get it too.
  def keep_command(variable) = "printf '#{t("agents.keep_prompt")}'; read -rs #{variable}; echo"

  # The tools whose commands the guide knows: that of the agent, or all of them when it uses another.
  def guided_tools(agent)
    known = %w[claude codex]
    known.select { |tool| agent.tool.downcase.include?(tool) }.presence || known
  end

  # It names the variable and never the token, which the tool reads each time that it opens.
  def connect_command(tool)
    case tool
    when "claude" then "claude mcp add --transport http --scope user unpivotal #{mcp_url} --header 'Authorization: Bearer ${UNPIVOTAL_TOKEN}'"
    when "codex" then "codex mcp add unpivotal --url #{mcp_url} --bearer-token-env-var UNPIVOTAL_TOKEN"
    end
  end

  # None of its tokens has been used, so whoever looks at its page still has to connect it.
  def not_connected?(agent) = agent.tokens.select { |token| token.persisted? && token.live? }.none?(&:last_used_at)

  # Whether an agent can enter, and when it last did.
  def agent_access(agent)
    return t("agents.access.turned_off") unless agent.on?

    live = agent.tokens.select(&:live?)
    return t("agents.access.no_token") if live.empty?

    last = live.filter_map(&:last_used_at).max
    last ? t("agents.show.last_used", moment: moment(last)) : t("agents.show.unused")
  end
end
