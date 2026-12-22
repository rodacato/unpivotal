require "rails_helper"

# A narrow window shows the panel marked data-focused alone, and the sidebar's rail of icons chooses it.
RSpec.describe "The board in a narrow window", type: :request do
  let(:cafe) { create_project(starting_velocity: 8) }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
    add_story(cafe, "Pagar con tarjeta guardada")
  end

  def focused = page.css("section.panel[data-focused]").map { |panel| panel["aria-label"] }
  def rail = page.css("nav.sidebar-one a")
  def in_rail(name) = rail.find { |link| link.text.squish == name }

  it "shows Current when nothing was chosen" do
    get project_path(cafe)

    expect(focused).to eq([ "Current" ])
    expect(in_rail("Current")["aria-current"]).to eq("true")
  end

  it "shows the panel chosen in the rail, even one the wide board keeps closed, and leaves the kept panels as they were" do
    kept = cafe.open_panels
    get project_path(cafe)

    get in_rail("Done")["href"]

    expect(focused).to eq([ "Done" ])
    expect(in_rail("Done")["aria-current"]).to eq("true")
    expect(cafe.reload.open_panels).to eq(kept)
  end

  it "opens from the title of the panel in view the list of every panel, which chooses one like the rail" do
    kept = cafe.open_panels
    get project_path(cafe)

    expect(page.at_css("#panel-current .panel-switch")["popovertarget"]).to eq("panel-menu")
    menu = page.css("#panel-menu a")
    expect(menu.map { |link| link.text.squish }).to eq(Project::PANELS.map { |panel| Project.panel_name(panel) })
    expect(menu.map { |link| link["href"] }).to eq(rail.map { |link| link["href"] })
    expect(menu.select { |link| link["aria-current"] }.map { |link| link.text.squish }).to eq([ "Current" ])

    get menu.find { |link| link.text.squish == "Icebox" }["href"]
    expect(focused).to eq([ "Icebox" ])
    expect(page.css("#panel-menu a[aria-current]").map { |link| link.text.squish }).to eq([ "Icebox" ])
    expect(cafe.reload.open_panels).to eq(kept)
  end

  it "draws a panel chosen in the rail for the narrow window only, so a wide one keeps its panels and their toggles" do
    cafe.update!(open_panels: %w[current backlog icebox])

    get project_path(cafe, focus: "done")

    expect(page.at_css("#panel-done")["data-narrow-only"]).not_to be_nil
    expect(page.css("nav.sidebar-toggles button[aria-pressed=true]").size).to eq(3)
  end

  it "puts a search beside the open panels of a wide board, whatever the rail chose" do
    cafe.update!(open_panels: %w[current backlog icebox])

    get project_path(cafe, focus: "done", searching: 1)

    expect(page.css("section.panel:not([data-narrow-only])").map { |panel| panel["aria-label"] }).to eq([ "Current", "Backlog", "Icebox", "Búsqueda" ])
  end

  it "keeps a story being added, with what is written in it, while the rail shows another panel" do
    get project_path(cafe, focus: "backlog")
    get page.css("a.panel-button").find { |link| link["aria-label"] == "Agregar en Icebox" }["href"]
    expect(focused).to eq([ "Icebox" ])

    get in_rail("Current")["href"]

    expect(focused).to eq([ "Current" ])
    expect(page.at_css("#panel-icebox form")).to be_present

    get in_rail("Icebox")["href"]

    expect(focused).to eq([ "Icebox" ])
  end

  it "shows a search in place of the panel in view, which comes back when the search closes" do
    get project_path(cafe, focus: "backlog")
    post search_path, params: { text: "tarjeta", project_id: cafe.id }, headers: { "Referer" => "http://www.example.com#{project_path(cafe, focus: "backlog")}" }
    follow_redirect!

    expect(focused).to eq([ "Búsqueda" ])

    get page.at_css("#panel-search .panel-close")["href"]

    expect(focused).to eq([ "Backlog" ])
  end

  it "closes a search when the rail goes back to Current" do
    get project_path(cafe, searching: 1, focus: "icebox")

    get in_rail("Current")["href"]

    expect(focused).to eq([ "Current" ])
    expect(page.at_css("#panel-search")).to be_nil
  end

  it "shows the panel where a story is being added, whatever the rail had chosen" do
    get project_path(cafe, focus: "backlog")

    get page.at_css(".top-bar a.button")["href"]

    expect(focused).to eq([ "Icebox" ])
  end

  it "has the spaces of My work in a row of their own, since the rail has no room for their names" do
    get root_path

    expect(page.css("nav.spaces-row a").map(&:text)).to eq([ "Todos", "Freelance" ])
  end
end
