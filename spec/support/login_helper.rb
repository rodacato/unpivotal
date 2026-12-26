module LoginHelper
  PASSWORD = "una-clave-inventada".freeze

  def create_owner
    Owner.create!(password: PASSWORD)
  end

  def log_in(password: PASSWORD)
    post session_path, params: { password: }
  end

  # As it is in production. The rest of the suite sends its forms without the token.
  def with_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    yield
  ensure
    ActionController::Base.allow_forgery_protection = false
  end
end
