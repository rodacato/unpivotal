require "rails_helper"

RSpec.describe "Where the settings are", type: :request do
  let!(:cafe) { create_project(name: "Cafetería Nube") }

  before do
    create_owner
    log_in
  end

  def project_settings = page.at_css(".sidebar-end a")
  def account = page.css(".account .account-item").map { |item| item.text.squish }

  it "has those of the project at the foot of its sidebar, and marks them once there" do
    get root_path
    expect(project_settings).to be_nil

    get project_path(cafe)
    expect(project_settings["href"]).to eq(edit_project_path(cafe))
    expect(project_settings["aria-current"]).to be_nil

    get edit_project_path(cafe)
    expect(project_settings["aria-current"]).to eq("page")
  end

  it "has those of the account and the way out on every page, and the sidebar has neither" do
    [ root_path, project_path(cafe), edit_project_path(cafe), settings_path, new_import_path ].each do |path|
      get path
      expect(account).to eq([ "Ajustes de la cuenta", "Cerrar sesión" ])
      expect(page.css(".sidebar").text).not_to include("Ajustes de la cuenta", "Cerrar sesión")
      expect(page.css(".top-bar a:not([data-only-found])").map(&:text)).not_to include(a_string_including("Ajustes del proyecto"))
    end
  end

  it "marks the account and not Mi trabajo in the settings of the account" do
    get settings_path

    expect(page.css(".top-bar [aria-current]").map { |mark| mark.text.squish }).to eq([ "Ajustes de la cuenta" ])
  end

  it "ends the session from the menu" do
    get root_path
    submit(page.at_css(".account form"), { _method: "delete" })

    get root_path
    expect(response).to redirect_to(new_session_path)
  end
end
