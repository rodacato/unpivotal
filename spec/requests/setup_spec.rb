require "rails_helper"

RSpec.describe "First setup", type: :request do
  def set_up(password: "una-clave-inventada", again: password)
    post setup_path, params: { password:, password_confirmation: again }
  end

  def connect(uid)
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:github] = OmniAuth::AuthHash.new(provider: "github", uid:)
    get "/auth/github/callback"
  ensure
    OmniAuth.config.mock_auth.delete(:github)
    OmniAuth.config.test_mode = false
  end

  it "is where a new installation leads" do
    [ root_path, new_session_path ].each do |page|
      get page
      expect(response).to redirect_to(setup_path)
    end
  end

  it "creates the owner with a password, and enters" do
    set_up

    expect(response).to redirect_to(root_path)
    get root_path
    expect(response.body).to include("Cerrar sesión")
    expect(Owner.first.authenticate("una-clave-inventada")).to be_truthy
  end

  it "says what is wrong with the password" do
    [ { password: "corta" }, { again: "otra-clave-inventada" } ].each do |wrong|
      set_up(**wrong)
      expect(response.body).to include("12 caracteres o más y ser la misma")
    end
    expect(Owner.count).to eq(0)
  end

  it "closes once there is an owner" do
    create_owner

    get setup_path
    expect(response).to redirect_to(new_session_path)
    set_up(password: "otra-clave-inventada")
    expect(response).to redirect_to(new_session_path)
    expect(Owner.first.authenticate("otra-clave-inventada")).to be(false)
  end

  it "keeps the first of two that finish at once" do
    create_owner
    allow(Setup).to receive(:pending?).and_return(true)

    set_up(password: "otra-clave-inventada")
    expect(response).to redirect_to(new_session_path)
    expect(Owner.first.authenticate("otra-clave-inventada")).to be(false)
  end

  context "with GitHub on", :git_hub_login do
    it "keeps the first account that connects, and no other" do
      get setup_path
      expect(page.at_css("form[action='/auth/github']")).to be_present
      expect(response.headers["content-security-policy"]).to include("form-action 'self' https://github.com")

      connect("1234567")
      expect(response).to redirect_to(root_path)
      connect("7654321")
      expect(response).to redirect_to(new_session_path)
      expect(Identity.pluck(:provider, :uid)).to eq([ %w[github 1234567] ])
    end

    it "keeps the first of two accounts that connect at once" do
      connect("1234567")
      allow(Setup).to receive(:pending?).and_return(true)

      connect("7654321")
      expect(Identity.pluck(:uid)).to eq([ "1234567" ])
    end

    it "takes no password" do
      set_up

      expect(response).to redirect_to(setup_path)
      expect(Owner.count).to eq(0)
    end

    it "says so when GitHub does not confirm who it is, and can be tried again" do
      get auth_failure_path
      follow_redirect!

      expect(response.body).to include("No se pudo entrar con GitHub", "Conectar mi cuenta de GitHub")
    end

    it "ends a session that was opened with the password" do
      Rails.configuration.x.git_hub_login = false
      create_owner
      log_in
      Rails.configuration.x.git_hub_login = true

      get root_path
      expect(response).to redirect_to(new_session_path)
    end

    it "gives nobody an installation that already has an owner" do
      owner = create_owner

      connect("7654321")
      expect(response).to redirect_to(new_session_path)
      expect([ owner.identities.count, Session.count ]).to eq([ 0, 0 ])
    end
  end
end
