# Gives the installation its owner: with GitHub, the account that connects after the code; without it, a password.
class SetupsController < ApplicationController
  skip_before_action :require_session
  before_action { redirect_to new_session_path unless Setup.pending? }
  helper_method :code_given?
  let_forms_go_to_git_hub only: :show

  def show
  end

  def create
    return reject(t("setups.wrong_code")) unless Setup.code?(params[:code].to_s)

    git_hub_login? ? wait_for_git_hub : create_owner
  end

  private

  def wait_for_git_hub
    session[:setup_code] = params[:code]
    redirect_to setup_path
  end

  def create_owner
    owner = Setup.finish_with_password(password: params[:password].to_s, password_confirmation: params[:password_confirmation].to_s)
    return redirect_to(new_session_path) unless owner
    return reject(t("setups.wrong_password")) unless owner.persisted?

    start_session_for(owner)
    redirect_to root_path
  end

  def reject(reason)
    flash.now[:alert] = reason
    render :show, status: :unprocessable_content
  end
end
