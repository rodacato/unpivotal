require "rails_helper"

RSpec.describe "Projects side by side", type: :request do
  let(:cafe) { create_project(starting_velocity: 8) }
  let(:shop) { create_project(name: "Tienda en línea", starting_velocity: 3) }
  let(:garden) { create_project(name: "Huerto", space: "Personal") }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def columns = page.css("main.side-by-side > section.panel").map { |column| column["aria-label"] }

  it "shows each active project of the space with its plan, and leaves out a paused one" do
    take(add_story(cafe, "Pagar con tarjeta"), "start")
    add_story(shop, "Abrir la caja")
    add_story(garden, "Regar")
    create_project(name: "En pausa").pauses.create!(paused_on: Date.new(2026, 12, 8))
    get side_by_side_path(space_id: cafe.space_id)

    expect(columns).to eq([ "Cafetería Nube", "Tienda en línea" ])
    expect(panel_text("Cafetería Nube")).to include("Velocidad 8", "Iteración 1", "Pagar con tarjeta Finish")
    expect(panel_text("Tienda en línea")).to include("Velocidad 3", "Iteración 2", "Abrir la caja")
  end

  it "shows each project's velocity with its gauge and the word, as the Backlog does on the board" do
    [ cafe, shop ].each { |project| add_story(project, "Algo de #{project.name}") }
    get side_by_side_path(space_id: cafe.space_id)

    gauges = [ "Cafetería Nube", "Tienda en línea" ].map { |name| panel(name).at_css(".panel-head .panel-velocity") }
    expect(gauges.map { |gauge| gauge.at_css("use")["href"] }).to all(eq("#icon-velocity"))
    expect(gauges.map { |gauge| gauge.text.squish }).to eq([ "Velocidad 8", "Velocidad 3" ])
  end

  it "says on the gauge that the velocity is still the starting one" do
    add_story(cafe, "Pagar con tarjeta")
    get side_by_side_path

    expect(panel("Cafetería Nube").at_css(".panel-velocity")["title"]).to eq("La velocidad es la inicial hasta cerrar la primera iteración que cuente.")
  end

  it "says on the gauge how many weeks the velocity comes from while fewer than three count" do
    take(add_story(cafe, "Pagar con tarjeta", points: 2), "start", "finish", "deliver", "accept")
    add_story(cafe, "Imprimir el ticket")
    travel_to BoardHelper::THURSDAY + 14.days
    log_in
    get side_by_side_path

    expect(panel("Cafetería Nube").at_css(".panel-velocity")["title"]).to eq("La velocidad sale de una sola semana; se asienta al cerrar tres.")
  end

  it "shows every space when none is chosen" do
    [ cafe, garden ].each { |project| add_story(project, "Algo de #{project.name}") }
    get side_by_side_path

    expect(columns).to contain_exactly("Cafetería Nube", "Huerto")
  end

  it "says the same about a release as the project's page" do
    [ 5, 3, 3 ].each { |points| add_story(cafe, "De #{points} puntos", points:) }
    release = add_story(cafe, "Abrir a clientes", type: "release", points: nil)
    run(:DateRelease, release.id, on: Date.new(2026, 12, 20))

    get project_path(cafe)
    on_its_page = row(release).text.squish
    get side_by_side_path
    expect(row(release).text.squish).to eq(on_its_page)
    expect(on_its_page).to include("1 semana tarde")
  end

  it "keeps the owner on this view after a step, and marks it in the sidebar" do
    story = add_story(cafe, "Pagar con tarjeta")
    get side_by_side_path

    expect(page.at_css(".sidebar a[aria-current='page']")["aria-label"]).to eq("Lado a lado")
    press("Start ##{story.number}")
    expect(request.path).to eq(side_by_side_path)
    expect(story.reload.state).to eq("started")
  end
end
