require "rails_helper"

RSpec.describe "First setup", type: :request do
  def set_up(code: Setup.code, password: "una-clave-inventada", again: password)
    post setup_path, params: { code:, password:, password_confirmation: again }
  end

  def connect(uid)
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:github] = OmniAuth::AuthHash.new(provider: "github", uid:)
    get "/auth/github/callback"
  ensure
    OmniAuth.config.mock_auth.delete(:github)
    OmniAuth.config.test_mode = false
  end

  it "is where a new installation leads, and shows no code" do
    [ root_path, new_session_path ].each do |page|
      get page
      expect(response).to redirect_to(setup_path)
    end

    follow_redirect!
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include(Setup.code)
  end

  it "creates the owner with a password, and enters" do
    set_up(code: " #{Setup.code.upcase} ")

    expect(response).to redirect_to(root_path)
    get root_path
    expect(response.body).to include("Cerrar sesión")
    expect(Owner.first.authenticate("una-clave-inventada")).to be_truthy
  end

  it "creates nobody without the code of the server" do
    [ "", "00000-00000-00000-00000", Setup.code.chop ].each do |code|
      set_up(code:)
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Ese no es el código")
    end
    expect(Owner.count).to eq(0)
  end

  it "says what is wrong with the password" do
    [ { password: "corta" }, { again: "otra-clave-inventada" } ].each do |wrong|
      set_up(**wrong)
      expect(response.body).to include("12 caracteres o más y ser la misma")
    end
    expect(Owner.count).to eq(0)
  end

  it "closes once there is an owner, also for whoever has the code" do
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
    it "keeps the account that connects after the code" do
      set_up
      follow_redirect!
      expect(page.at_css("form[action='/auth/github']")).to be_present
      expect(response.headers["content-security-policy"]).to include("form-action 'self' https://github.com")

      connect("1234567")
      expect(response).to redirect_to(root_path)
      expect(Identity.pluck(:provider, :uid)).to eq([ %w[github 1234567] ])
    end

    it "lets in no account that connects without the code" do
      connect("7654321")

      expect(response).to redirect_to(setup_path)
      expect([ Owner.count, Identity.count, Session.count ]).to eq([ 0, 0, 0 ])
    end

    it "says so when GitHub does not confirm who it is, and can be tried again" do
      set_up
      get auth_failure_path
      follow_redirect!

      expect(response.body).to include("No se pudo entrar con GitHub", "Conectar mi cuenta de GitHub")
    end

    it "does not replace an account that connected in the meantime" do
      set_up
      Owner.let_in_from_git_hub("1234567")

      connect("7654321")
      expect(Identity.pluck(:uid)).to eq([ "1234567" ])
      expect(Session.count).to eq(0)
    end

    it "keeps the first of two accounts that connect at once" do
      set_up
      code = Setup.code
      Owner.let_in_from_git_hub("1234567")
      allow(Setup).to receive_messages(pending?: true, code:)

      connect("7654321")
      expect(Identity.pluck(:uid)).to eq([ "1234567" ])
      expect(Session.count).to eq(0)
    end

    it "asks for a new code when it opens again, also in a browser that had given the old one" do
      create_owner
      old = Setup.code
      set_up
      Owner.first.update!(password: "otra-clave-inventada")

      connect("7654321")
      expect(Identity.count).to eq(0)
      set_up(code: old)
      expect(response.body).to include("Ese no es el código")
    end

    it "takes the place of a session that was opened with the password" do
      Rails.configuration.x.git_hub_login = false
      create_owner
      log_in
      Rails.configuration.x.git_hub_login = true

      get root_path
      expect(response).to redirect_to(setup_path)
    end

    it "is also for an owner who had a password until now" do
      owner = create_owner
      set_up
      connect("1234567")

      expect(owner.identities.pluck(:uid)).to eq([ "1234567" ])
      expect(owner.sessions.count).to eq(1)
    end
  end
end
