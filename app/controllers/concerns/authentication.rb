module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_session
    helper_method :signed_in?
  end

  private

  def signed_in?
    Current.session.present?
  end

  def require_session
    Current.session = Session.active.find_by(id: cookies.signed[:session_id])
    redirect_to new_session_path unless signed_in?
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
