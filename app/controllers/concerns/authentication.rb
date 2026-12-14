module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_session
    helper_method :signed_in?, :git_hub_login?
  end

  class_methods do
    # A browser checks this policy again when the form is sent on to GitHub.
    def let_forms_go_to_git_hub(**on)
      content_security_policy(**on) { |policy| policy.form_action :self, "https://github.com" if git_hub_login? }
    end
  end

  private

  def signed_in?
    Current.session.present?
  end

  # One door at a time: with GitHub on, the password opens nothing.
  def git_hub_login?
    Rails.configuration.x.git_hub_login
  end

  def require_session
    Current.session = Session.active.find_by(id: cookies.signed[:session_id])
    # A session from before GitHub was turned on is of no use until an account is let in.
    redirect_to entrance_path if Setup.pending? || !signed_in?
  end

  # Checked again each time, because a code stops being good.
  def code_given?
    Setup.code?(session[:setup_code].to_s)
  end

  def entrance_path
    Setup.pending? ? setup_path : new_session_path
  end

  def start_session_for(owner)
    Session.expired.delete_all
    session = owner.sessions.create!
    cookies.signed[:session_id] = {
      value: session.id, expires: Session::LIFETIME, httponly: true, same_site: :lax
    }
  end

  def end_session
    Current.session.destroy!
    cookies.delete(:session_id)
  end
end
