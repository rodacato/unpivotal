require "rails_helper"

RSpec.describe "The language of the interface", type: :request do
  before do
    create_owner
    log_in
  end

  def html_lang = page.at_css("html")["lang"]

  it "is Spanish until the owner chooses another" do
    get settings_path

    expect(html_lang).to eq("es-MX")
    expect(page.at_css("h1").text).to eq("Espacios")
  end

  it "shows every page in English once the owner chooses it" do
    patch locale_path, params: { locale: "en" }
    follow_redirect!

    expect(html_lang).to eq("en")
    expect(page.at_css("h1").text).to eq("Spaces")
    expect(page.at_css(".notice").text).to include("the interface is in English")
  end

  it "keeps the language for the next login" do
    patch locale_path, params: { locale: "en" }
    delete session_path
    get new_session_path

    expect(html_lang).to eq("en")
  end

  it "refuses a language that does not exist and keeps the one it had" do
    patch locale_path, params: { locale: "fr" }

    expect(Owner.sole.locale).to eq("es")
    expect(flash[:alert]).to eq("Ese idioma no existe aquí. Elige Español o English.")
  end
end
