class AgentTokensController < ApplicationController
  # Answers with the page instead of going to it, because the text of the token is kept nowhere to be shown later.
  def create
    @agent = Agent.find(params[:agent_id])
    @token = AgentToken.issue(@agent, computer: params[:computer].to_s)
    response.headers["Cache-Control"] = "no-store"
    render "agents/show", status: @token.persisted? ? :created : :unprocessable_content
  end

  def destroy
    token = AgentToken.find(params[:id])
    token.revoke
    flash[:said] = t("agents.revoked", computer: token.computer)
    redirect_to token.agent, status: :see_other
  end
end
