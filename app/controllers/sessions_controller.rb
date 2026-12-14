class SessionsController < ApplicationController
  skip_before_action :require_session, only: %i[new create]
  # Counted for everyone together: behind a proxy, a client can invent its own address.
  rate_limit to: 10, within: 3.minutes, by: -> { "owner" }, only: :create, with: :too_many_attempts

  # A browser checks this policy again when the form is sent on to GitHub.
  content_security_policy only: :new do |policy|
    policy.form_action :self, "https://github.com" if git_hub_login?
  end

  def new
  end

  def create
    return redirect_to(new_session_path) if git_hub_login?
    # A start without the values of GitHub, as in a rollback by hand, must not bring the password back.
    return reject(:needs_git_hub, :unprocessable_content) if Identity.exists?

    owner = Owner.first&.authenticate(params[:password].to_s)
    return reject(:wrong_password, :unprocessable_content) unless owner

    start_session_for(owner)
    redirect_to root_path
  end

  def destroy
    end_session
    session.delete(:search)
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
