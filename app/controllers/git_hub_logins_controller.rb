# Where GitHub sends the browser back. OmniAuth has already checked the answer, and env holds whose account it is.
class GitHubLoginsController < ApplicationController
  skip_before_action :require_session

  def create
    account = request.env["omniauth.auth"]
    identity = Identity.find_by(provider: Identity::GIT_HUB, uid: account.uid) if account
    return refuse_login(:unknown_account) unless identity

    start_session_for(identity.owner)
    redirect_to root_path
  end

  def failure
    refuse_login(:failed)
  end

  private

  def refuse_login(reason)
    redirect_to new_session_path, alert: t("git_hub_logins.#{reason}")
  end
end
