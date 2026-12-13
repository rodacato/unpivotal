module LoginHelper
  PASSWORD = "una-clave-inventada".freeze

  def create_owner
    Owner.create!(password: PASSWORD)
  end

  def log_in(password: PASSWORD)
    post session_path, params: { password: }
  end
end
