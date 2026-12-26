# Where GitHub sends the browser back. OmniAuth has already checked the answer, and env holds whose account it is.
class GitHubLoginsController < ApplicationController
  skip_before_action :require_session
  # It only says the login is off, and the page that asks can be older than its session.
  skip_forgery_protection only: :off # nosemgrep: ruby.rails.security.audit.rails-skip-forgery-protection.rails-skip-forgery-protection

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

  def off
    return head(:not_found) if git_hub_login?

    refuse_login(:off)
  end

  private

  def owner_of(account)
    return Setup.finish_with_git_hub(account.uid) if Setup.pending?

    Identity.find_by(provider: Identity::GIT_HUB, uid: account.uid)&.owner
  end

  def refuse_login(reason)
    redirect_to entrance_path, alert: t("git_hub_logins.#{reason}")
  end
end
