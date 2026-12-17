require "rails_helper"

RSpec.describe "Login with GitHub", :git_hub_login, type: :request do
  let(:owner) { create_owner }

  before { owner.identities.create!(provider: "github", uid: "1234567") }

  # GitHub's answer, without GitHub. The rest of the suite runs OmniAuth as it is.
  def come_back_as(uid)
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:github] = uid.is_a?(Symbol) ? uid : OmniAuth::AuthHash.new(provider: "github", uid:)
    get "/auth/github/callback"
    follow_redirect! while response.redirect?
  ensure
    OmniAuth.config.mock_auth.delete(:github)
    OmniAuth.config.test_mode = false
  end

  def with_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    yield
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  it "opens the app for the account of the owner" do
    come_back_as("1234567")

    expect(request.path).to eq(root_path)
    expect(response.body).to include("Cerrar sesión")
    expect(owner.sessions.count).to eq(1)
  end

  it "refuses any other account, and says so" do
    come_back_as("7654321")

    expect(request.path).to eq(new_session_path)
    expect(response.body).to include("Esa cuenta de GitHub no puede entrar aquí")
    expect(Session.count).to eq(0)
  end

  it "says so when GitHub does not confirm who it is" do
    come_back_as(:access_denied)

    expect(response.body).to include("No se pudo entrar con GitHub")
    expect(Session.count).to eq(0)
  end

  it "goes to GitHub asking for no permission, with a proof for the way back" do
    with_forgery_protection do
      get new_session_path
      form = page.at_css("form[action='/auth/github']")
      post "/auth/github", params: { authenticity_token: form.at_css("[name=authenticity_token]")["value"] }
    end
    address = URI(response.location)
    asked = Rack::Utils.parse_query(address.query)

    expect([ address.host, address.path ]).to eq([ "github.com", "/login/oauth/authorize" ])
    expect(asked).to include("client_id" => "invented-id", "redirect_uri" => "http://www.example.com/auth/github/callback", "code_challenge_method" => "S256")
    expect(asked.values_at("state", "code_challenge")).to all(be_present)
    expect(asked).not_to include("scope")
  end

  it "does not start from another site's form, or from a link" do
    with_forgery_protection { post "/auth/github" }
    expect(response.location).not_to include("github.com")

    get "/auth/github"
    expect(response).to have_http_status(:not_found)
  end

  it "refuses an answer that this browser did not ask for" do
    get "/auth/github/callback", params: { code: "robado", state: "inventado" }
    follow_redirect! while response.redirect?

    expect(response.body).to include("No se pudo entrar con GitHub")
    expect(Session.count).to eq(0)
  end

  it "closes the door of the password" do
    get new_session_path
    expect(page.at_css("input[type=password]")).to be_nil

    log_in
    expect(response).to redirect_to(new_session_path)
    expect(Session.count).to eq(0)
  end

  it "keeps that door closed when the app starts without the values of GitHub", git_hub_login: false do
    log_in

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Aquí se entra con GitHub")
    expect(Session.count).to eq(0)
  end

  it "says what the server lacks when a page from before it lost the login goes to GitHub", git_hub_login: false do
    get "/auth/github"
    follow_redirect!

    expect(request.path).to eq(new_session_path)
    expect(response.body).to include("Entrar con GitHub está apagado", "LOGIN_GITHUB_ID y LOGIN_GITHUB_SECRET")
    expect(page.at_css("input[type=password]")).to be_present
  end

  it "takes the button of that page to the same answer" do
    expect(Rails.application.routes.recognize_path("/auth/github", method: :post)).to eq(controller: "git_hub_logins", action: "off")
  end

  it "offers only the password when it is off", git_hub_login: false do
    get new_session_path

    expect(page.at_css("form[action='/auth/github']")).to be_nil
    expect(page.at_css("input[type=password]")).to be_present
  end
end
