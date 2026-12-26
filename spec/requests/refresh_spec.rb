require "rails_helper"

RSpec.describe "The automatic refresh of a board", type: :request do
  let(:space) { Space.create!(name: "Personal") }
  let(:huerto) { Project.create!(name: "Huerto", space:, began_on: Date.new(2026, 12, 10)) }
  let(:nube) { Project.create!(name: "Nube", space:, began_on: Date.new(2026, 12, 10)) }

  before do
    create_owner
    log_in
  end

  def every = page.at_css("#refresh")&.[]("data-refresh-every-value")

  it "brings the board every 30 seconds until the owner chooses" do
    get project_path(huerto)

    expect(every).to eq("30")
  end

  it "follows what the owner chose in the settings of the account" do
    patch refresh_path, params: { every: "15" }
    follow_redirect!
    expect(page.at_css("input[name=every][checked]")["value"]).to eq("15")

    get project_path(huerto)
    expect(every).to eq("15")
  end

  it "leaves the board as it was before when it is off" do
    patch refresh_path, params: { every: "0" }
    get project_path(huerto)

    expect(every).to be_nil
  end

  it "refuses a time that is not in the list and keeps the one it had" do
    [ "1", "", "nunca" ].each do |other|
      patch refresh_path, params: { every: other }

      expect(flash[:alert]).to eq("Elige una de las opciones de la lista.")
      expect(Owner.sole.refresh_every).to eq(30)
    end
  end

  it "does not make its project the one that the owner was in" do
    get project_path(huerto)
    get project_path(nube), headers: { "X-Auto-Refresh" => "true" }
    expect(response).to have_http_status(:ok)

    get root_path
    expect(session[:project_id]).to eq(huerto.id)
  end

  it "leaves the notice of an action for the page that answers it" do
    patch refresh_path, params: { every: "60" }
    get project_path(huerto), headers: { "X-Auto-Refresh" => "true" }
    get settings_path

    expect(page.at_css(".notice").text).to include("se usa en cada tablero")
  end

  it "brings the search that its window shows, and leaves the last one for the others" do
    post search_path, params: { project_id: huerto.id, text: "factura" }
    get project_path(huerto, searching: 1), headers: { "X-Auto-Refresh" => "true", "X-Search" => "ri%C3%B1on" }
    expect(page.at_css("#search-text")["value"]).to eq("riñon")

    get project_path(huerto, searching: 1)
    expect(page.at_css("#search-text")["value"]).to eq("factura")
  end

  it "sends to the login when the session ended" do
    delete session_path
    get project_path(huerto), headers: { "X-Auto-Refresh" => "true" }

    expect(response).to redirect_to(new_session_path)
  end
end
