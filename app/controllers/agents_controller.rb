# The agents of the team. Their handle is chosen once.
class AgentsController < ApplicationController
  before_action :set_agent, except: :create

  def create
    @agent = Agent.new(params.expect(agent: %i[handle name tool role]))
    return redirect_to(@agent, status: :see_other) if @agent.save

    @spaces = Space.in_order
    render "settings/show", status: :unprocessable_content
  end

  def show
  end

  def update
    if @agent.update(params.expect(agent: %i[name tool role]))
      flash[:said] = t("agents.saved", name: @agent.name)
      redirect_to @agent, status: :see_other
    else
      render :show, status: :unprocessable_content
    end
  end

  def turn_off
    @agent.update!(turned_off_at: Time.current)
    redirect_to @agent, status: :see_other
  end

  def turn_on
    @agent.update!(turned_off_at: nil)
    redirect_to @agent, status: :see_other
  end

  private

  def set_agent
    @agent = Agent.find(params[:id])
  end
end
