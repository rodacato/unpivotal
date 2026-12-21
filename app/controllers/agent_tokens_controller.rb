class AgentTokensController < ApplicationController
  # Answers with the page instead of going to it, because the text of the token is kept nowhere to be shown later.
  def create
    @agent = Agent.find(params[:agent_id])
    @token = AgentToken.issue(@agent, computer: params[:computer].to_s, can:, **reach)
    response.headers["Cache-Control"] = "no-store"
    render "agents/show", status: @token.persisted? ? :created : :unprocessable_content
  end

  def destroy
    token = AgentToken.find(params[:id])
    token.revoke
    flash[:said] = t("agents.revoked", computer: token.computer)
    redirect_to token.agent, status: :see_other
  end

  private

  # "space-3" or "project-7", and "" for the whole board. Anything else is refused, never read as the whole board.
  def reach
    case params.fetch(:reach)
    when "" then {}
    when /\Aspace-(\d+)\z/ then { space: Space.find($1) }
    when /\Aproject-(\d+)\z/ then { project: Project.active.find($1) }
    else raise ActionController::BadRequest, "reach"
    end
  end

  # The boxes that were marked. The form always sends the list, empty when none was, so a request without it, or with a
  # value it does not know, is refused instead of taken as anything.
  def can
    marked = params.fetch(:can)
    raise ActionController::BadRequest, "can" unless marked.is_a?(Array) && (marked - [ "" ] - AgentToken::CAN).empty?

    marked - [ "" ]
  end
end
