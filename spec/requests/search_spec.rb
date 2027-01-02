require "rails_helper"

RSpec.describe "Searching", type: :request do
  let(:cafe) { create_project(starting_velocity: 8) }
  let(:tasks) { create_project(name: "Mis pendientes", space: "Empleo") }
  let!(:card) { add_story(cafe, "Pagar con tarjeta de crédito") }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def search(text, from: project_path(cafe))
    get from
    submit(page.at_css("form.search"), page.css("form.search input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }.merge("text" => text))
  end

  def found = page.css(".row-found .row-title").map { |link| link.text.sub(/\A#\d+/, "") }

  it "finds every word in titles, descriptions and notes, whatever the capitals and accents" do
    described = add_story(cafe, "Cobro", description: "Con tarjeta de otro banco")
    noted = add_story(cafe, "Recibo")
    run(:WriteNote, noted.id, body: "Falta la TARJETA")

    search("tarjeta")
    expect(found).to eq([ card, described, noted ].map(&:title))
    search("CREDITO tarjeta")
    expect(found).to eq([ card.title ])
    search("100%")
    expect(found).to be_empty
    expect(panel_text("Búsqueda")).to include("Nada con esas palabras.")
  end

  it "finds a word in a task or a label too" do
    tasked = add_story(cafe, "Cobro")
    run(:AddTasks, tasked.id, text: "Probar con una TARJETA vencida")
    labelled = add_story(cafe, "Recibo")
    run(:AddLabel, labelled.id, text: "tarjetas")
    run(:RemoveTask, run(:AddTasks, add_story(cafe, "Sin tarea").id, text: "tarjeta").value!.data["task_ids"].first)

    search("tarjeta")
    expect(found).to eq([ card, tasked, labelled ].map(&:title))
  end

  def matches = page.css(".row-found").to_h { |row| [ row.at_css(".row-title").text.sub(/\A#\d+/, ""), row.at_css(".row-match")&.text&.squish ] }

  it "says where it found a word that the row does not show, with the piece that has it" do
    tasked = add_story(cafe, "Consultar el menú", description: "Los alérgenos van al final.")
    run(:AddTasks, tasked.id, text: "Indicar ALÉRGENOS")
    noted = add_story(cafe, "Recibo")
    run(:WriteNote, noted.id, body: "**Ojo:** #{"antes " * 20}los alérgenos #{"después " * 20}")
    described = add_story(cafe, "Cobro", description: "Ver [la guía](https://example.com/alergenos)")
    labelled = add_story(cafe, "Postres")
    run(:AddLabel, labelled.id, text: "alérgenos")
    add_story(cafe, "Alérgenos del día", description: "alérgenos")

    search("alergenos")

    expect(matches).to match(
      tasked.title => "Tarea: Indicar ALÉRGENOS", noted.title => /\ANota: …(antes )+los alérgenos( después)+…\z/,
      described.title => "Descripción: Ver [la guía](https://example.com/alergenos)", labelled.title => nil, "Alérgenos del día" => nil
    )
    expect(page.css(".row-match mark").map(&:text)).to eq(%w[ALÉRGENOS alérgenos alergenos])
  end

  it "says where it found a word that is only in a label left out of the row" do
    hidden = add_story(cafe, "Barrer")
    tasked = add_story(cafe, "Trapear")
    [ hidden, tasked ].each { |story| %w[a b c zona].each { |name| run(:AddLabel, story.id, text: name) } }
    run(:AddTasks, tasked.id, text: "Cerrar la zona")

    search("zona")
    expect(matches).to eq(hidden.title => "Etiqueta: zona", tasked.title => "Tarea: Cerrar la zona")
  end

  it "reads an accent written apart from its letter as the same word" do
    noted = add_story(cafe, "Recibo")
    run(:WriteNote, noted.id, body: "Sin ale\u0301rgenos")
    titled = add_story(cafe, "Ale\u0301rgenos", description: "alérgenos")

    search("alergenos")
    expect(matches).to eq(noted.title => "Nota: Sin alérgenos", titled.title => nil)
    expect(page.css(".row-match mark").map(&:text)).to eq(%w[alérgenos])
  end

  it "reads a curly apostrophe or a long dash as the one on the keyboard" do
    noted = add_story(cafe, "Recibo")
    run(:WriteNote, noted.id, body: "We don’t charge twice, 10–20")

    search("don't")
    expect(matches).to eq(noted.title => "Nota: We don’t charge twice, 10–20")
    expect(page.css(".row-match mark").map(&:text)).to eq(%w[don’t])
    search("10-20")
    expect(page.css(".row-match mark").map(&:text)).to eq(%w[10–20])
  end

  it "reads the Russian ё as е, as the database does" do
    run(:WriteNote, add_story(cafe, "Recibo").id, body: "Купить ёлку")

    search("елку")
    expect(page.css(".row-match mark").map(&:text)).to eq(%w[ёлку])
  end

  it "marks the word that was written and not another with the same first consonants" do
    run(:WriteNote, add_story(cafe, "Recibo").id, body: "한국 학교")

    search("학교")
    expect(page.css(".row-match mark").map(&:text)).to eq(%w[학교])
  end

  it "says it for the word that is missing when the title has the others, and not for a number or a filter" do
    story = add_story(cafe, "Cobrar en caja")
    run(:AddTasks, story.id, text: "Falta la propina <b>incluida</b>")
    run(:AddLabel, story.id, text: "pagos")

    search("cobrar propina etiqueta:pagos")
    expect(matches).to eq(story.title => "Tarea: Falta la propina <b>incluida</b>")
    search("##{story.number} etiqueta:pagos")
    expect(matches).to eq(story.title => nil)
  end

  it "keeps a label to its stories in a project, in a space by its name, or everywhere" do
    run(:AddLabel, card.id, text: "pagos")
    run(:AddLabel, add_story(create_project(name: "Tienda"), "Cobrar en caja").id, text: "pagos")
    run(:AddLabel, add_story(tasks, "Pagar la renta").id, text: "pagos")
    add_story(cafe, "Pagos sin etiqueta")

    search("etiqueta:pagos")
    expect(found).to eq([ card.title ])
    search("etiqueta:PAGOS", from: root_path(space_id: cafe.space_id))
    expect(found).to eq([ card.title, "Cobrar en caja" ])
    search("etiqueta:pagos", from: root_path)
    expect(found).to eq([ card.title, "Cobrar en caja", "Pagar la renta" ])
  end

  it "reads label: as etiqueta:, the word of the English interface" do
    run(:AddLabel, card.id, text: "pagos")
    add_story(cafe, "Pagos sin etiqueta")

    search("label:pagos")
    expect(found).to eq([ card.title ])
  end

  it "finds a story by its number" do
    add_story(cafe, "Otra")
    search("##{card.number}")

    expect(found).to eq([ card.title ])
  end

  it "finds by a number every story that has it in the projects searched, each with its project" do
    access = add_story(tasks, "Renovar la tarjeta de acceso")

    search("##{card.number}", from: root_path)
    expect(found).to eq([ card.title, access.title ])
    expect(page.css(".row-found .row-project").map(&:text)).to eq([ "Cafetería Nube", "Mis pendientes" ])
    search("##{card.number}")
    expect(found).to eq([ card.title ])
  end

  it "groups them by panel, in the order of the plan, with what was accepted in an earlier week at the end" do
    add_story(cafe, "Tarjeta guardada", panel: "icebox", points: nil)
    take(add_story(cafe, "Tarjeta nueva", points: 5), "start", "finish", "deliver", "accept", now: BoardHelper::THURSDAY - 7.days)
    take(add_story(cafe, "Tarjeta vencida", points: 2), "start")
    run(:Archive, add_story(cafe, "Tarjeta vieja").id)
    search("tarjeta")

    expect(panel_text("Búsqueda")).to match(/\Atarjeta × 4 historias · 10 puntos Buscar en todo Freelance Current1 .*vencida Finish Backlog1 .*crédito Iteración 2 Start Icebox1 .*guardada Done1 .*nueva Accepted\z/)
    expect(panel("Búsqueda").css(".row-estimate .point").map { |point| point["aria-label"] }).to eq([ "1 punto", *%w[2 3 5 8].map { |points| "#{points} puntos" } ])
  end

  it "is one more panel, which takes the place of none" do
    search("tarjeta")
    in_view = -> { page.css("section.panel").map { it["aria-label"] } }
    expect(in_view.call).to eq(%w[Current Backlog Icebox Búsqueda])
    expect(page.css("nav.sidebar-toggles button[aria-pressed=true]").size).to eq(3)

    press("Panel Done", inside: page.at_css(".sidebar"))
    expect(in_view.call).to eq(%w[Current Backlog Icebox Done Búsqueda])
    get panel("Búsqueda").at_css("a[aria-label='Cerrar la búsqueda']")["href"]
    expect(in_view.call).to eq(%w[Current Backlog Icebox Done])
  end

  it "keeps what was open, and stays after changing a story" do
    search("tarjeta", from: project_path(cafe, open: card.id))
    expect(page.at_css("#open-#{card.id}")).to be_present

    press("Start ##{card.number}", inside: panel("Búsqueda"))
    expect(panel_text("Búsqueda")).to include("Current1")
    expect(panel("Búsqueda").at_css("button[aria-label='Finish ##{card.number}']")).to be_present
  end

  it "covers one space or all of them from My work, and keeps the spaces apart" do
    add_story(tasks, "Renovar la tarjeta de acceso")

    search("tarjeta", from: root_path)
    expect(found).to eq([ card.title, "Renovar la tarjeta de acceso" ])
    search("tarjeta", from: root_path(space_id: tasks.space_id))
    expect(found).to eq([ "Renovar la tarjeta de acceso" ])
    expect(page.at_css("#search-text")["value"]).to eq("tarjeta")
  end

  it "never writes in an address what was searched for, and forgets it on logging out" do
    search("tarjeta")
    expect(request.fullpath).to eq(project_path(cafe, searching: 1))
    expect(page.css("a, form").map { |element| element["href"] || element["action"] }.join).not_to include("tarjeta")

    delete session_path
    log_in
    get search_path
    expect(page.text).to include("Escribe arriba qué buscas.")
  end

  it "closes with an empty search" do
    search("tarjeta")
    search("  ", from: project_path(cafe, searching: 1))

    expect(panel("Búsqueda")).to be_nil
  end

  it "leaves what was accepted this week in Current, as the board does, until the week ends" do
    take(add_story(cafe, "Tarjeta nueva"), "start", "finish", "deliver", "accept")
    search("nueva")
    expect(panel("Búsqueda").css(".band-title").map(&:text)).to eq(%w[Current])

    search("tarjeta")
    expect(panel("Búsqueda").css(".band-title").map(&:text)).to eq(%w[Current Backlog])

    travel_to BoardHelper::THURSDAY + 7.days
    search("tarjeta")
    expect(panel("Búsqueda").css(".band-title").map(&:text)).to eq(%w[Backlog Done])
  end

  it "lists what was accepted this week first in Current, as the board does, and never cuts it before what comes later" do
    take(add_story(cafe, "Tarjeta vencida"), "start")
    take(add_story(cafe, "Tarjeta nueva"), "start", "finish", "deliver", "accept")
    add_story(cafe, "Tarjeta guardada", panel: "icebox", points: nil)

    search("tarjeta")
    expect(found).to eq([ "Tarjeta nueva", "Tarjeta vencida", card.title, "Tarjeta guardada" ])

    stub_const("Search::MOST", 2)
    search("tarjeta")
    expect(found).to eq([ "Tarjeta nueva", "Tarjeta vencida" ])
  end

  it "finds an epic and a label whatever the accents" do
    run(:ChangeEpic, card.id, epic_id: cafe.epics.create!(name: "Menú del día", position: 1).id)
    run(:AddLabel, card.id, text: "menú")

    [ %(epic:"menu del dia"), %(epic:"MENÚ DEL DÍA"), "etiqueta:menu", "etiqueta:MENÚ", "label:menù" ].each do |filter|
      search(filter)
      expect(found).to eq([ card.title ]), filter
    end
  end

  it "keeps apart two epics or labels of a project that only differ in an accent, and not those of two projects" do
    other = add_story(cafe, "Guardar la tarjeta")
    elsewhere = add_story(create_project(name: "Tienda"), "Cobrar en caja")
    { card => "Menú", other => "Menu", elsewhere => "Menú" }.each.with_index(1) do |(story, name), position|
      run(:ChangeEpic, story.id, epic_id: story.project.epics.create!(name:, position:).id)
      run(:AddLabel, story.id, text: name.downcase)
    end

    %w[epic etiqueta].each do |filter|
      search("#{filter}:menú")
      expect(found).to eq([ card.title ]), filter
      search("#{filter}:menu")
      expect(found).to eq([ other.title ]), filter
      search("#{filter}:menu", from: root_path)
      expect(found).to eq([ other.title, elsewhere.title ]), filter
      search("#{filter}:menù")
      expect(found).to eq([ card.title, other.title ]), filter
    end
  end

  it "keeps only the stories of an epic with epic:, by its name whatever the capitals, with or without quotes" do
    pagos = cafe.epics.create!(name: "Pagos con tarjeta", position: 1)
    run(:ChangeEpic, card.id, epic_id: pagos.id)
    other = add_story(cafe, "Guardar la tarjeta")
    shop = create_project(name: "Tienda en línea")
    elsewhere = add_story(shop, "Pagar con tarjeta en la tienda")
    run(:ChangeEpic, elsewhere.id, epic_id: shop.epics.create!(name: "Pagos con tarjeta", position: 1).id)

    search(%(epic:"pagos con TARJETA"))
    expect(found).to eq([ card.title ])
    search(%(tarjeta epic:"Pagos con tarjeta"))
    expect(found).to eq([ card.title ])
    search("epic:Nada")
    expect(found).to be_empty
    expect(other.epic).to be_nil
  end

  it "reads a quoted epic whole, even when its name holds etiqueta:" do
    run(:ChangeEpic, card.id, epic_id: cafe.epics.create!(name: "Diseño etiqueta:ui", position: 1).id)

    search(Search.for_epic("Diseño etiqueta:ui"))
    expect(found).to eq([ card.title ])
  end

  # An advance replaces the page, and with it what is being written on the board.
  it "from the board draws over the same page, and from another one opens its own" do
    get project_path(cafe)
    expect(page.at_css("form.search")["data-turbo-action"]).to eq("replace")
    get edit_project_path(cafe)
    expect(page.at_css("form.search")["data-turbo-action"]).to be_nil
  end
end
