class SessionsController < ApplicationController
  skip_before_action :require_session, only: %i[new create]
  rate_limit to: 10, within: 3.minutes, only: :create, with: :too_many_attempts

  def new
  end

  def create
    owner = Owner.first&.authenticate(params[:password].to_s)
    return reject(:wrong_password, :unprocessable_content) unless owner

    start_session_for(owner)
    redirect_to root_path
  end

  def destroy
    end_session
    redirect_to new_session_path, status: :see_other
  end

  private

  def too_many_attempts
    reject(:too_many_attempts, :too_many_requests)
  end

  def reject(reason, status)
    flash.now[:alert] = t("sessions.create.#{reason}")
    render :new, status:
  end
end
