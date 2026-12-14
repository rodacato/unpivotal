# Where GitHub sends the browser back. OmniAuth has already checked the answer, and env holds whose account it is.
class GitHubLoginsController < ApplicationController
  skip_before_action :require_session

  def create
    account = request.env["omniauth.auth"]
    owner = owner_of(account) if account
    return refuse_login(:unknown_account) unless owner

    start_session_for(owner)
    redirect_to root_path
  end

  def failure
    refuse_login(:failed)
  end

  private

  # The first account that connects stays, but only in the browser that gave the code.
  def owner_of(account)
    return Owner.let_in_from_git_hub(account.uid) if session.delete(:setting_up) && Setup.pending?

    Identity.find_by(provider: Identity::GIT_HUB, uid: account.uid)&.owner
  end

  def refuse_login(reason)
    redirect_to entrance_path, alert: t("git_hub_logins.#{reason}")
  end
end
