require "rails_helper"

RSpec.describe "Changing several stories at once", type: :request do
  let(:cafe) { create_project(starting_velocity: 8) }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def hidden(form) = form.css("input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }
  def boxes = page.css("input.row-check[form=selection]")

  def send_chosen(to, *stories, project: cafe, **fields)
    get project_path(project, selecting: 1)
    form = page.at_css("form#selection")
    expect(form.at_css("button[name=to][value='#{to}']")).to be_present
    submit(form, hidden(form).merge("to" => to, "ids" => stories.map(&:id), **fields.stringify_keys))
  end

  def undo_all
    form = page.at_css("#notice form")
    submit(form, hidden(form).merge("ids" => form.css("input[name='ids[]']").map { |input| input["value"] }))
  end

  it "shows no boxes until the owner chooses Seleccionar, and then none on an accepted story" do
    accepted = take(add_story(cafe, "Ya aceptada", panel: "current"), "start", "finish", "deliver", "accept")
    open = add_story(cafe, "Abierta")

    get project_path(cafe, accepted_shown: 1)
    expect(boxes).to be_empty
    expect(page.at_css("a.select-start").text).to eq("Seleccionar")

    get page.at_css("a.select-start")["href"]
    expect(boxes.map { |box| box["value"] }).to eq([ open.id.to_s ])
    expect(boxes.map { |box| box["value"] }).not_to include(accepted.id.to_s)
    expect(page.at_css("form#selection").text.squish).to include("Mandar al Backlog Mandar al Icebox Archivar Quitar selección")
  end

  it "sends the chosen ideas to the end of the Backlog in their order, and leaves the features without points in the Icebox" do
    add_story(cafe, "Ya planeada")
    third = add_story(cafe, "Tercera", panel: "icebox", type: "chore", points: nil)
    unpointed = add_story(cafe, "Sin puntos", panel: "icebox", points: nil)
    first = add_story(cafe, "Primera", panel: "icebox", points: 2)

    send_chosen("backlog", third, unpointed, first)

    expect(titles(cafe, "backlog")).to eq([ "Ya planeada", "Primera", "Tercera" ])
    expect(titles(cafe, "icebox")).to eq([ "Sin puntos" ])
    expect(notice).to start_with("2 historias pasaron al final del Backlog, en su orden. ##{unpointed.number} se quedó en el Icebox: le faltan puntos.")
    expect(request.fullpath).not_to include("selecting")
  end

  it "moves nothing when every chosen feature lacks points, and says which ones" do
    one = add_story(cafe, "Una", panel: "icebox", points: nil)
    two = add_story(cafe, "Otra", panel: "icebox", points: nil)

    send_chosen("backlog", one, two)

    expect(titles(cafe, "icebox")).to eq([ "Otra", "Una" ])
    expect(notice).to start_with("##{two.number} y ##{one.number} se quedaron en el Icebox: les faltan puntos.")
  end

  it "sends stories of Current and the Backlog to the top of the Icebox in their order, Unstarted" do
    add_story(cafe, "Idea vieja", panel: "icebox")
    started = take(add_story(cafe, "En curso"), "start")
    planned = add_story(cafe, "Planeada")

    send_chosen("icebox", planned, started)

    expect(titles(cafe, "icebox")).to eq([ "En curso", "Planeada", "Idea vieja" ])
    expect(started.reload.state).to eq("unstarted")
    expect(notice).to start_with("2 historias regresaron arriba del Icebox, en su orden.")
  end

  it "archives every chosen story" do
    one = add_story(cafe, "Una")
    two = add_story(cafe, "Otra", panel: "icebox")

    send_chosen("archive", one, two)

    expect([ one, two ].map { |story| story.reload.archived_at }).to all(be_present)
    expect(notice).to start_with("2 historias archivadas.")
  end

  it "puts every story back in its list, place and state with one Deshacer" do
    add_story(cafe, "Antes")
    started = take(add_story(cafe, "En curso"), "start")
    planned = add_story(cafe, "Planeada")
    add_story(cafe, "Después")
    backlog = titles(cafe, "backlog")

    send_chosen("icebox", planned, started)
    undo_all

    expect(titles(cafe, "backlog")).to eq(backlog)
    expect(started.reload).to have_attributes(list: "current", state: "started")
    expect(notice).to start_with("Volvieron 2 historias a como estaban.")
  end

  it "says which part it could not undo, when a story changed again after the selection" do
    one = add_story(cafe, "Una")
    two = add_story(cafe, "Otra")
    send_chosen("archive", one, two)
    undo_form = page.at_css("#notice form")
    run(:Restore, two.id)

    submit(undo_form, hidden(undo_form).merge("ids" => undo_form.css("input[name='ids[]']").map { |input| input["value"] }))

    expect(one.reload.archived_at).to be_nil
    expect(notice).to start_with("Volvieron 1 de 2. Las demás cambiaron después y se quedan así.")
  end

  it "says how many chosen stories stayed as they were because they changed after the page showed them" do
    one = add_story(cafe, "Una")
    two = add_story(cafe, "Otra")
    get project_path(cafe, selecting: 1)
    form = page.at_css("form#selection")
    run(:Archive, two.id)

    submit(form, hidden(form).merge("to" => "icebox", "ids" => [ one.id, two.id ]))

    expect(notice).to start_with("1 historia regresó arriba del Icebox. 1 historia se quedó como estaba: cambió desde que la elegiste.")
  end

  it "names the stories that Deshacer changes, so a note being written in one stops it" do
    one = add_story(cafe, "Una")
    two = add_story(cafe, "Otra")

    send_chosen("archive", one, two)

    expect(page.at_css("#notice form")["data-changes-story"].split(",")).to contain_exactly(one.id.to_s, two.id.to_s)
  end

  it "gives every chosen story the label, as a story does, and one that had it keeps it once" do
    one = add_story(cafe, "Una")
    two = add_story(cafe, "Otra", panel: "icebox")
    run(:AddLabel, two.id, text: "pagos")

    send_chosen("label", one, two, label: "Pagos")

    expect([ one, two ].map { |story| story.reload.labels.pluck(:name) }).to all(eq([ "pagos" ]))
    expect(cafe.labels.pluck(:name)).to eq([ "pagos" ])
    expect(notice).to start_with("2 historias tienen la etiqueta pagos.")
    expect(page.at_css("#notice form")).to be_nil
  end

  it "has Poner as the first button of the bar, so Enter in the label field labels and moves nothing" do
    add_story(cafe, "Una")

    get project_path(cafe, selecting: 1)

    expect(page.at_css("form#selection button[type=submit], form#selection button:not([type])")["value"]).to eq("label")
  end

  it "labels nothing when the label cannot be written, and says why" do
    one = add_story(cafe, "Una")

    send_chosen("label", one, label: "pagos: tarjeta")

    expect(one.reload.labels).to be_empty
    expect(notice).to start_with("Una etiqueta va sin comas, dos puntos ni comillas.")
  end

  it "offers only the other projects of the space to move to" do
    create_project(name: "Tienda en línea")
    create_project(name: "Mis pendientes", space: "Empleo")

    get project_path(cafe, selecting: 1)

    expect(page.css("form#selection .selection-projects button").map(&:text)).to eq([ "Pasar a Tienda en línea" ])
  end

  it "moves the chosen stories on top of the other project's Icebox in their order, and one Deshacer brings them back" do
    shop = create_project(name: "Tienda en línea")
    add_story(shop, "Catálogo", panel: "icebox", points: nil)
    started = take(add_story(cafe, "En curso"), "start")
    planned = add_story(cafe, "Planeada")
    numbers = [ started.number, planned.number ]

    send_chosen("project:#{shop.id}", planned, started)

    expect(titles(shop, "icebox")).to eq([ "En curso", "Planeada", "Catálogo" ])
    expect(started.reload).to have_attributes(project: shop, state: "unstarted")
    expect(notice).to start_with("2 historias pasaron a Tienda en línea, arriba del Icebox, en su orden.")

    undo_all

    expect([ started.reload, planned.reload ].map { |story| [ story.project, story.number ] }).to eq([ [ cafe, numbers[0] ], [ cafe, numbers[1] ] ])
    expect(started).to have_attributes(list: "current", state: "started")
  end

  it "moves nothing to a project of another space" do
    job = create_project(name: "Mis pendientes", space: "Empleo")
    one = add_story(cafe, "Una")
    get project_path(cafe, selecting: 1)
    form = page.at_css("form#selection")

    submit(form, hidden(form).merge("to" => "project:#{job.id}", "ids" => [ one.id ]))

    expect(one.reload.project).to eq(cafe)
    expect(notice).to start_with(I18n.t("refusals.project_gone"))
  end

  it "leaves alone a story of another project sent with the chosen ones" do
    mine = add_story(cafe, "Mía")
    theirs = add_story(create_project(name: "Tienda en línea"), "Ajena")

    send_chosen("archive", mine, theirs)

    expect(mine.reload.archived_at).to be_present
    expect(theirs.reload.archived_at).to be_nil
    expect(notice).to start_with("1 historia archivada.")
  end

  it "puts the chosen stories in an epic, tells how many, and Deshacer takes them all out" do
    epic = cafe.epics.create!(name: "Pagos", position: 1)
    already = add_story(cafe, "Ya en Pagos")
    run(:ChangeEpic, already.id, epic_id: epic.id)
    stories = [ add_story(cafe, "Primera"), add_story(cafe, "Segunda") ]

    send_chosen("epic:#{epic.id}", already, *stories)

    expect(stories.map { |story| story.reload.epic }).to eq([ epic, epic ])
    expect(notice).to start_with("2 historias quedaron en el epic Pagos.")

    undo_all

    expect(stories.map { |story| story.reload.epic }).to eq([ nil, nil ])
    expect(already.reload.epic).to eq(epic)
  end

  it "takes the chosen stories out of their epic, and offers no epic menu while the project has none" do
    get project_path(cafe, selecting: 1)
    expect(page.at_css("form#selection").text).not_to include("Elegir epic")

    story = add_story(cafe)
    run(:ChangeEpic, story.id, epic_id: cafe.epics.create!(name: "Pagos", position: 1).id)

    send_chosen("epic:none", story)

    expect(story.reload.epic).to be_nil
    expect(notice).to start_with("1 historia quedó sin epic.")
  end

  it "puts no story in an epic of another project" do
    other = create_project(name: "Tienda en línea").epics.create!(name: "Catálogo", position: 1)
    cafe.epics.create!(name: "Pagos", position: 1)
    story = add_story(cafe)

    get project_path(cafe, selecting: 1)
    form = page.at_css("form#selection")
    submit(form, hidden(form).merge("to" => "epic:#{other.id}", "ids" => [ story.id ]))

    expect(story.reload.epic).to be_nil
    expect(notice).to start_with("Ese epic no es de este proyecto")
  end
end
