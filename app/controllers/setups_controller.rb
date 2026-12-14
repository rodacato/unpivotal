# Gives a new installation its owner: the first GitHub account that connects, or a password when that login is off.
class SetupsController < ApplicationController
  skip_before_action :require_session
  before_action { redirect_to new_session_path unless Setup.pending? }
  let_forms_go_to_git_hub only: :show

  def show
  end

  def create
    return redirect_to(setup_path) if git_hub_login?

    owner = Setup.finish_with_password(password: params[:password].to_s, password_confirmation: params[:password_confirmation].to_s)
    return redirect_to(new_session_path) unless owner
    return refuse_password unless owner.persisted?

    start_session_for(owner)
    redirect_to root_path
  end

  private

  def refuse_password
    flash.now[:alert] = t("setups.wrong_password")
    render :show, status: :unprocessable_content
  end
end
