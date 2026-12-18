require "rails_helper"

RSpec.describe "Panel headers and the sidebar", type: :request do
  let(:cafe) { create_project(starting_velocity: 5) }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def header_icon(name) = panel(name).at_css(".panel-title use")["href"]
  def toggle(name) = page.at_css("nav.sidebar-toggles button[aria-label='Panel #{name}']")

  it "starts each panel header with the icon its panel has in the sidebar" do
    cafe.update!(open_panels: Project::PANELS)

    get project_path(cafe)

    Project::PANELS.each do |key|
      expect(header_icon(Project.panel_name(key))).to eq("#icon-#{key}")
    end
  end

  it "starts the search header with the magnifier" do
    get project_path(cafe)
    submit(page.at_css("form.search"), page.css("form.search input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }.merge("text" => "tarjeta"))

    expect(header_icon("Búsqueda")).to eq("#icon-search")
  end

  it "names the velocity of the Backlog in words beside its gauge, so a newcomer reads what the number is" do
    get project_path(cafe)

    velocity = panel("Backlog").at_css(".panel-velocity")
    expect(velocity.at_css("use")["href"]).to eq("#icon-velocity")
    expect(velocity.at_css(".only-read")).to be_nil
    expect(velocity.text.squish).to eq("Velocidad 5")
  end

  it "marks an open panel in the sidebar with the bar and as pressed" do
    cafe.update!(open_panels: %w[current backlog])

    get project_path(cafe)

    expect(toggle("Backlog")["aria-pressed"]).to eq("true")
    expect(toggle("Backlog")["class"].split).to include("sidebar-open")
  end

  it "leaves a closed panel in the sidebar without the bar and not pressed" do
    cafe.update!(open_panels: %w[current backlog])

    get project_path(cafe)

    expect(toggle("Icebox")["aria-pressed"]).to eq("false")
    expect(toggle("Icebox")["class"].split).not_to include("sidebar-open")
  end
end
