class AgentTokensController < ApplicationController
  # Answers with the page instead of going to it, because the text of the token is kept nowhere to be shown later.
  def create
    @agent = Agent.find(params[:agent_id])
    @token = AgentToken.issue(@agent, computer: params[:computer].to_s, only_notes: only_notes?, **reach)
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

  # As with reach, what cannot be read is refused, never taken as everything.
  def only_notes?
    case params.fetch(:does)
    when "everything" then false
    when "notes" then true
    else raise ActionController::BadRequest, "does"
    end
  end
end
