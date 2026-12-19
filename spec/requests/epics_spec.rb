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
    get page_of(story)
    form = page.at_css("form[action='#{epic_story_path(story)}']")
    submit(form, hidden(form).merge("epic_id" => epic&.id.to_s))
  end

  def add_in_epic(epic, title)
    get project_path(cafe, epic: epic.id)
    form = page.at_css("form#epic-add-#{epic.id}")
    submit(form, hidden(form).merge("title" => title))
  end

  def bring(epic, text)
    get project_path(cafe, epic: epic.id)
    form = page.at_css("form#epic-bring-#{epic.id}")
    submit(form, hidden(form).merge("story" => text))
  end

  def offered(epic) = page.css("datalist#epic-bring-list-#{epic.id} option").map { |option| option["value"] }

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

    get page_of(story)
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
    last_week = Board.new(cafe, today: Date.current).iteration(2).ends_on
    expect(epics_panel.at_css(".epic-ends").text).to eq("Terminaría el #{I18n.l(last_week, format: "%-d %b")}")
  end

  it "draws an epic of many points as one continuous bar with one part per state" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    accepted = take(add_story(cafe, "Guardar una tarjeta", panel: "current", points: 8), "start", "finish", "deliver", "accept")
    started = take(add_story(cafe, "Pagar con tarjeta", panel: "current", points: 5), "start")
    planned = [ 8, 8, 8, 5, 3 ].map.with_index(1) { |points, index| add_story(cafe, "Pago #{index}", points:) }
    [ accepted, started, *planned ].each { |story| run(:ChangeEpic, story.id, epic_id: epic.id) }

    get project_path(cafe)

    bar = epics_panel.at_css("#epic-#{epic.id} .pace svg")
    expect(bar["viewBox"]).to eq("0 0 45 1")
    expect(bar.css("rect").map { |part| [ part["class"], part["x"], part["width"] ] })
      .to eq([ %w[pace-accepted 0 8], %w[pace-in-progress 8 5], %w[pace-planned 13 32] ])
    expect(epics_panel.css("#epic-#{epic.id} .pace span")).to be_empty
  end

  it "leaves its epic behind when the story moves to another project, and Deshacer brings both back" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    shop = create_project(name: "Tienda en línea")
    story = add_story(cafe)
    run(:ChangeEpic, story.id, epic_id: epic.id)

    get page_of(story)
    press("Pasar a Tienda en línea")

    expect(story.reload).to have_attributes(project: shop, epic: nil)

    press("Deshacer", inside: page.at_css("#notice"))

    expect(story.reload).to have_attributes(project: cafe, epic:)
  end

  it "adds a new story from an open epic on top of the Icebox, already in the epic, and its history says both" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    add_story(cafe, "Una idea de antes", panel: "icebox", points: nil)

    add_in_epic(epic, "Pagar con vales")

    story = cafe.stories.find_by!(title: "Pagar con vales")
    expect(story).to have_attributes(list: "icebox", epic:)
    expect(titles(cafe, "icebox").first).to eq("Pagar con vales")
    expect(notice).to start_with("##{story.number} quedó en el epic Pagos.")
    expect(epics_panel.at_css("#epic-#{epic.id} .epic-open")).to be_present

    get page_of(story)
    expect(history.first(2)).to eq([ "Epic: Pagos", "Creada en el Icebox" ])
  end

  it "adds no story when the epic of the form is of another project" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    other = create_project(name: "Tienda en línea").epics.create!(name: "Catálogo", position: 1)
    get project_path(cafe, epic: epic.id)
    form = page.at_css("form#epic-add-#{epic.id}")

    submit(form, hidden(form).merge("epic_id" => other.id.to_s, "title" => "Pagar con vales"))

    expect(notice).to start_with("Ese epic no es de este proyecto")
    expect(Story.where(title: "Pagar con vales")).to be_empty
  end

  it "brings an existing story by the #N and title of its list, and Deshacer takes it out again" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    story = add_story(cafe, "Guardar una tarjeta")

    bring(epic, "##{story.number} Guardar una tarjeta")

    expect(story.reload.epic).to eq(epic)
    expect(notice).to start_with("##{story.number} quedó en el epic Pagos.")

    press("Deshacer", inside: page.at_css("#notice"))

    expect(story.reload.epic).to be_nil
  end

  it "brings a story by its bare #N or its bare number" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    one, other = add_story(cafe, "Guardar una tarjeta"), add_story(cafe, "Pagar con vales")

    bring(epic, "##{one.number}")
    bring(epic, " #{other.number} ")

    expect([ one.reload.epic, other.reload.epic ]).to eq([ epic, epic ])
  end

  it "refuses a number that no story of the project has, and changes nothing" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    story = add_story(cafe, "Guardar una tarjeta")

    bring(epic, "#99 Pagar con vales")

    expect(notice).to start_with("No hay una historia #99 en este proyecto.")
    expect(story.reload.epic).to be_nil
    expect(Event.where(kind: "epic_changed")).to be_empty
  end

  it "brings a story by its whole title, whatever its capitals" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    story = add_story(cafe, "Guardar una tarjeta")

    bring(epic, " guardar una TARJETA ")

    expect(story.reload.epic).to eq(epic)
  end

  it "refuses a title that names no story, or two, and says to write its #N or choose from the list" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    2.times { add_story(cafe, "Pagar con vales") }

    [ "Guardar una tarjeta", "Pagar con vales" ].each do |text|
      bring(epic, text)
      expect(notice).to start_with("No hay una historia con ese título que pueda entrar. Escribe su #N, o elígela de la lista.")
    end
    expect(Event.where(kind: "epic_changed")).to be_empty
  end

  it "reads a title that starts with a number as a title, not as the #N of another story" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    other = add_story(cafe, "Guardar una tarjeta")
    titled = add_story(cafe, "#{other.number} pagos pendientes")

    bring(epic, "#{other.number} pagos pendientes")

    expect([ other.reload.epic, titled.reload.epic ]).to eq([ nil, epic ])
  end

  it "brings an accepted story by its #N, as its own Epic line does, though the list does not suggest it" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    done = take(add_story(cafe, "Ya aceptada", panel: "current"), "start", "finish", "deliver", "accept")

    bring(epic, "##{done.number}")

    expect(done.reload.epic).to eq(epic)
  end

  it "does not take a story of another project, even by a number that exists there" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    shop = create_project(name: "Tienda en línea")
    add_story(cafe, "Guardar una tarjeta")
    elsewhere = 3.times.map { |index| add_story(shop, "Catálogo #{index}") }.last

    bring(epic, "##{elsewhere.number} Catálogo 2")

    expect(notice).to start_with("No hay una historia ##{elsewhere.number} en este proyecto.")
    expect(elsewhere.reload.epic).to be_nil
    expect(epic.stories).to be_empty
  end

  it "offers in its list only the stories that could join it: not accepted, archived or already in it" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    other_epic = cafe.epics.create!(name: "Pedidos", position: 2)
    free = add_story(cafe, "Sin epic")
    in_other = add_story(cafe, "En otro epic")
    run(:ChangeEpic, in_other.id, epic_id: other_epic.id)
    inside = add_story(cafe, "Ya en Pagos")
    run(:ChangeEpic, inside.id, epic_id: epic.id)
    take(add_story(cafe, "Ya aceptada", panel: "current", points: 1), "start", "finish", "deliver", "accept")
    run(:Archive, add_story(cafe, "Archivada").id)
    add_story(create_project(name: "Tienda en línea"), "De otro proyecto")

    get project_path(cafe, epic: epic.id)

    expect(offered(epic)).to eq([ "##{free.number} Sin epic", "##{in_other.number} En otro epic" ])
  end
end
