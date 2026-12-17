require "rails_helper"

RSpec.describe "Epics", type: :request do
  let(:cafe) { create_project(starting_velocity: 8) }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
    cafe.update!(open_panels: %w[current backlog epics])
  end

  def hidden(form) = form.css("input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }
  def epics_panel = page.at_css("#panel-epics")
  def epic_names = epics_panel.css(".epic-name").map(&:text)
  def facts_of(name) = epics_panel.css(".epic").find { |epic| epic.at_css(".epic-name").text == name }.at_css(".epic-facts").text.squish
  def history = page.css(".history li > span").map { |line| line.text.squish }

  def create_epic(name, description = "")
    get project_path(cafe)
    get epics_panel.css("a").find { |link| link.text.include?("epic") }["href"]
    form = page.at_css("form.epic-form")
    submit(form, hidden(form).merge("name" => name, "description" => description))
  end

  def choose_epic(story, epic)
    get story_path(story)
    form = page.at_css("form[action='#{epic_story_path(story)}']")
    submit(form, hidden(form).merge("epic_id" => epic&.id.to_s))
  end

  it "has its panel in the sidebar, and says what an epic is while there is none" do
    get project_path(cafe)

    expect(page.css("nav.sidebar-toggles .sidebar-name").map(&:text)).to include("Epics")
    expect(epics_panel.text.squish).to include("Un epic junta historias que van juntas", "Crear el primer epic")
  end

  it "creates an epic with what it is for, and shows it open" do
    create_epic("Pagos", "Pagar sin volver a escribir la tarjeta.")

    expect(epic_names).to eq([ "Pagos" ])
    expect(epics_panel.at_css(".epic-open").text).to include("Pagar sin volver a escribir la tarjeta.", "Editar epic")
  end

  it "refuses an epic without a name, or with the name of another, and says why" do
    create_epic("Pagos")
    create_epic("pagos ")

    expect(notice).to start_with("El nombre del epic ya existe")
    expect(cafe.epics.count).to eq(1)

    create_epic("  ")

    expect(notice).to start_with("El nombre del epic no puede quedar vacío")
  end

  it "opens its stories in a panel named as the epic when its name is pressed, and its details with the arrow" do
    epic = cafe.epics.create!(name: "Pagos con tarjeta", position: 1, description: "Sin volver a escribirla.")
    story = add_story(cafe, "Guardar una tarjeta")
    add_story(cafe, "Fuera del epic")
    run(:ChangeEpic, story.id, epic_id: epic.id)

    get project_path(cafe)
    press("Historias del epic Pagos con tarjeta")

    search_panel = page.at_css("#panel-search")
    expect(search_panel.at_css(".panel-head").text.squish).to start_with("Pagos con tarjeta epic")
    expect(search_panel.css(".row-found .row-title").map { |title| title.text.sub(/\A#\d+/, "") }).to eq([ "Guardar una tarjeta" ])

    get project_path(cafe)
    get epics_panel.at_css("a[aria-label='Abrir Pagos con tarjeta']")["href"]
    expect(epics_panel.at_css(".epic-open").text).to include("Sin volver a escribirla.")
  end

  it "refuses a name with quotes, which a search could not write" do
    create_epic(%(Pagos "rápidos"))

    expect(notice).to start_with("El nombre del epic va sin comillas")
    expect(cafe.epics).to be_empty
  end

  it "edits the name and what it is for" do
    create_epic("Pagos")
    epic = cafe.epics.first
    get epics_panel.css("a").find { |link| link.text == "Editar epic" }["href"]
    form = page.at_css("form#epic-form-#{epic.id}")

    submit(form, hidden(form).merge("name" => "Cobros", "description" => "Cobrar con tarjeta."))

    expect(epic.reload).to have_attributes(name: "Cobros", description: "Cobrar con tarjeta.")
  end

  it "moves an epic up and down without moving any story" do
    first, second = %w[Pagos Pedidos].map.with_index(1) { |name, position| cafe.epics.create!(name:, position:) }
    story = add_story(cafe)
    order = titles(cafe, "backlog")

    get project_path(cafe, epic: second.id)
    press("Subir Pedidos")

    expect(epic_names).to eq(%w[Pedidos Pagos])
    expect(titles(cafe, "backlog")).to eq(order)

    get project_path(cafe, epic: first.id)
    expect(epics_panel.text).not_to include("Bajar")
    expect(story.reload.position).to eq(story.position)
  end

  it "puts a story in an epic of its project, tells it, and Deshacer takes it out" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    create_project(name: "Tienda en línea").epics.create!(name: "Catálogo", position: 1)
    story = add_story(cafe)

    get story_path(story)
    expect(page.css("select#epic-#{story.id} option").map(&:text)).to eq([ "Sin epic", "Pagos" ])

    choose_epic(story, epic)

    expect(story.reload.epic).to eq(epic)
    expect(notice).to start_with("##{story.number} quedó en el epic Pagos.")
    expect(history.first).to eq("Epic: Pagos")

    press("Deshacer", inside: page.at_css("#notice"))

    expect(story.reload.epic).to be_nil
  end

  it "takes no epic of another project" do
    story = add_story(cafe)
    other = create_project(name: "Tienda en línea").epics.create!(name: "Catálogo", position: 1)
    cafe.epics.create!(name: "Pagos", position: 1)

    choose_epic(story, other)

    expect(story.reload.epic).to be_nil
    expect(notice).to start_with("Ese epic no es de este proyecto")
  end

  it "shows its points by how far along they are, its blocked stories and ideas apart, and when it would end" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    accepted = take(add_story(cafe, "Guardar una tarjeta", panel: "current", points: 3), "start", "finish", "deliver", "accept")
    started = take(add_story(cafe, "Pagar con tarjeta", panel: "current", points: 2), "start")
    planned = add_story(cafe, "Propina sugerida", points: 8)
    blocked = add_story(cafe, "Elegir método de pago", points: 5)
    run(:Block, blocked.id, reason: "Espera la pasarela")
    idea = add_story(cafe, "Pagar en efectivo", panel: "icebox", points: nil)
    add_story(cafe, "Fuera del epic", points: 3)
    [ accepted, started, planned, blocked, idea ].each { |story| run(:ChangeEpic, story.id, epic_id: epic.id) }

    get project_path(cafe)

    expect(facts_of("Pagos")).to eq("3 de 18 puntos aceptados · 1 bloqueada · 1 idea en el Icebox")
    expect(epics_panel.css(".epic .pace span").size).to eq(18)
    last_week = Board.new(cafe, today: Date.current).iteration(2).ends_on
    expect(epics_panel.at_css(".epic-ends").text).to eq("Terminaría el #{I18n.l(last_week, format: "%-d %b")}")
  end

  it "leaves its epic behind when the story moves to another project, and Deshacer brings both back" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    shop = create_project(name: "Tienda en línea")
    story = add_story(cafe)
    run(:ChangeEpic, story.id, epic_id: epic.id)

    get story_path(story)
    press("Pasar a Tienda en línea")

    expect(story.reload).to have_attributes(project: shop, epic: nil)

    press("Deshacer", inside: page.at_css("#notice"))

    expect(story.reload).to have_attributes(project: cafe, epic:)
  end
end
