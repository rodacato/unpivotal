require "rails_helper"

RSpec.describe "Login", type: :request do
  before { create_owner }

  it "sends every page to the login when there is no session" do
    # An old address only sends to a page, which is checked here on its own.
    pages = Rails.application.routes.routes.reject { |route| route.internal || route.app.try(:app).try(:redirect?) }.filter_map do |route|
      path = route.path.spec.to_s.delete_suffix("(.:format)")
      path if route.verb == "GET" && route.defaults[:controller] != "rails/health"
    end - [ new_session_path ]

    expect(pages).to include(root_path)
    pages.each do |page|
      get page
      follow_redirect! if response.location.to_s.include?(auth_failure_path)
      expect(response).to redirect_to(new_session_path), "#{page} answered without a session"
    end
  end

  it "opens the empty app with the right password" do
    log_in
    follow_redirect!

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Crea tu primer proyecto", "Cerrar sesión")
  end

  it "refuses a wrong password and says so" do
    log_in(password: "otra-clave-cualquiera")

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Esa no es la contraseña")
    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  it "stops answering after ten attempts in three minutes" do
    10.times { log_in(password: "otra-clave-cualquiera") }
    log_in

    expect(response).to have_http_status(:too_many_requests)
    travel 4.minutes
    log_in
    expect(response).to redirect_to(root_path)
  end

  it "counts the attempts even when each one claims another address" do
    codes = Array.new(11) do |n|
      post session_path, params: { password: "otra-clave-cualquiera" },
                         headers: { "REMOTE_ADDR" => "10.0.0.5", "X-Forwarded-For" => "203.0.113.#{n}" }
      response.status
    end

    expect(codes.last).to eq(429)
  end

  it "keeps the session for 14 days" do
    log_in

    travel 14.days - 1.minute
    get root_path
    expect(response).to have_http_status(:ok)
  end

  it "refuses an older session even if its cookie is still valid" do
    log_in
    Session.update_all(created_at: 14.days.ago - 1.minute)

    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  it "ends the session on the server when logging out" do
    log_in
    stolen_cookie = cookies[:session_id]
    delete session_path

    cookies[:session_id] = stolen_cookie
    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  it "hides the cookie from scripts" do
    log_in

    expect(response.headers["set-cookie"].to_s).to match(/session_id=.*httponly/i)
  end

  it "accepts no one when there is no owner yet" do
    Owner.delete_all
    log_in

    expect(response).to have_http_status(:unprocessable_content)
  end
end
