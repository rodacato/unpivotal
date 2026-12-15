class AgentTokensController < ApplicationController
  # Answers with the page instead of going to it, because the text of the token is kept nowhere to be shown later.
  def create
    @agent = Agent.find(params[:agent_id])
    @token = AgentToken.issue(@agent, computer: params[:computer].to_s, **reach)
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

  # "space-3" or "project-7". Nothing chosen is the whole board.
  def reach
    kind, id = params[:reach].to_s.split("-", 2)
    case kind
    when "space" then { space: Space.find(id) }
    when "project" then { project: Project.find(id) }
    else {}
    end
  end
end
