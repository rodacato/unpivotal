require "rails_helper"

RSpec.describe "The board", type: :request do
  let(:project) { create_project(starting_velocity: 8) }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def fill_story(panel:, **fields)
    get project_path(project, adding: panel)
    submit(page.at_css("form.add"), { panel:, type: "feature" }.merge(fields))
  end

  it "shows the type of every row with its name, for a reader and on hover" do
    feature = add_story(project, "Pagar con tarjeta")
    bug = add_story(project, "El cobro se duplica", type: "bug", points: nil)
    chore = add_story(project, "Actualizar gemas", panel: "icebox", type: "chore", points: nil)
    get project_path(project)

    kinds = [ feature, bug, chore ].map { |story| row(story).at_css(".row-kind") }
    expect(kinds.map { |kind| kind.at_css("svg")["aria-label"] }).to eq(%w[Feature Bug Chore])
    expect(kinds.map { |kind| kind["title"] }).to eq(%w[Feature Bug Chore])
  end

  describe "a row" do
    it "shows the points of a feature as a glyph of bars, which says them in words without taking room" do
      story = add_story(project, "Pagar con tarjeta", points: 5)
      get project_path(project)

      points = row(story).at_css(".row-points")
      expect(points.css(".points-glyph rect").size).to eq(4)
      expect(points.text).to be_blank
      expect(points.to_h.slice("role", "aria-label", "title").values).to eq([ "img", "5 puntos", "5 puntos" ])
    end

    it "shows no points for a bug or a chore" do
      bug = add_story(project, "El cobro se duplica", type: "bug", points: nil)
      chore = add_story(project, "Actualizar gemas", type: "chore", points: nil)
      get project_path(project)

      expect([ bug, chore ].map { |story| row(story).at_css(".row-points").children }).to all(be_empty)
    end

    it "puts the box to choose it after its next step, at the end" do
      story = add_story(project, "Pagar con tarjeta")
      get project_path(project)

      expect(row(story).element_children.map { |child| child["class"] }.last(2)).to eq(%w[row-actions row-select])
      expect(row(story).at_css(".row-actions .step").text).to eq("Start")
      expect(row(story).at_css(".row-select > .row-check")).to be_present
    end

    it "shows its epic and its labels on the second line, the epic first" do
      story = add_story(project, "Pagar con tarjeta")
      run(:ChangeEpic, story.id, epic_id: project.epics.create!(name: "Pagos", position: 1).id)
      run(:AddLabel, story.id, text: "tarjeta")
      get project_path(project)

      facts = row(story).at_css(".row-facts")
      expect(facts.css(".row-epic, .row-label").map(&:text).map(&:squish)).to eq(%w[Pagos tarjeta])
      expect(facts.at_css(".row-epic")["aria-label"]).to eq("Historias del epic Pagos")
    end
  end

  describe "adding" do
    it "needs only a title in the Icebox, and leaves a new form ready" do
      fill_story(panel: "icebox", title: "Pedir a domicilio")

      expect(panel_text("Icebox")).to include("Pedir a domicilio")
      expect(notice).to include("quedó en el Icebox.")
      expect(page.at_css("form.add input[name=title]")["value"]).to be_nil
    end

    it "empties the form after a story is saved, and only then" do
      fill_story(panel: "backlog", title: "Sin puntos")
      expect(notice).to include("Una feature del plan necesita puntos")
      expect(page.at_css("[data-notice-emptied-value]")).to be_nil

      fill_story(panel: "backlog", title: "Con puntos", points: 2)
      expect(page.at_css("[data-notice-emptied-value]")["data-notice-emptied-value"]).to eq(page.at_css("form.add")["id"])

      add_story(project, "De otra ventana")
      press("Start ##{Story.find_by(title: "Con puntos").number}")
      expect(page.at_css("[data-notice-emptied-value]")["data-notice-emptied-value"]).to be_empty
    end

    it "puts a story where it was added, last in the Backlog" do
      fill_story(panel: "backlog", title: "Primera", points: 8)
      fill_story(panel: "backlog", title: "Segunda", points: 8)
      fill_story(panel: "current", title: "Urgente", points: 3)

      expect(titles(project, "current")).to eq(%w[Urgente])
      expect(titles(project, "backlog")).to eq(%w[Primera Segunda])
      expect(panel_text("Current")).to include("Urgente")
    end

    it "keeps what is open when a story is added from the top bar" do
      story = add_story(project)
      get project_path(project, open: story.id)
      get page.at_css("a:contains('Nueva historia')")["href"]

      expect(page.at_css("#open-#{story.id}")).to be_present
      expect(panel("Icebox").at_css("form.add")).to be_present
    end

    it "opens the panel that was closed" do
      project.update!(open_panels: [ "current" ])
      get project_path(project)
      get page.at_css("a:contains('Nueva historia')")["href"]

      expect(panel("Icebox").at_css("form.add")).to be_present
    end

    it "has the shape of an open story, with where the story goes in its title" do
      get project_path(project, adding: "icebox")
      form = page.at_css("form.add")

      expect(form.at_css(".add-title")["placeholder"]).to eq("Título · queda arriba del Icebox")
      expect(form.at_css(".story-data").css("select, [type=radio]").map { it["name"] }).to eq(%w[type points points points points points])
      expect(form.css("details.add-fold > summary").map(&:text)).to eq(%w[Bloqueada Descripción])
      expect(form.at_css("details.add-fold #add-description-icebox")).to be_present
    end

    it "has beside the points the line that says why a bug or a chore has none" do
      get project_path(project, adding: "icebox")
      data = page.at_css("form.add .story-data")

      expect(data.at_css(".add-points + .add-no-points").text).to eq("Un bug o un chore no llevan puntos: no cuentan en la velocidad.")
    end

    it "sits where the story will enter: after the stories of the Backlog" do
      add_story(project, "Ya estaba")
      get project_path(project, adding: "backlog")

      body = panel("Backlog").at_css(".panel-body")
      expect(body.element_children.last["id"]).to eq("add-backlog")
      expect(body.at_css("#add-backlog .add-title")["placeholder"]).to eq("Título · entra al final del Backlog")
    end
  end

  describe "the plan" do
    it "cuts the Backlog into weeks by velocity" do
      { "Uno" => 5, "Dos" => 5, "Tres" => 5 }.each { |title, points| add_story(project, title, points:) }
      get project_path(project)

      expect(panel_text("Current")).to match(/Iteración 1 7–13 dic 0 por terminar · caben 8 más/)
      expect(panel_text("Backlog")).to match(/Velocidad 8.*Iteración 2 14–20 dic 8 de 8 planeados.*Uno.*Iteración 3 21–27 dic 7 de 8 planeados.*Dos.*Tres/)
    end

    it "brings what fits only when the owner asks" do
      { "Uno" => 5, "Dos" => 3, "Tres" => 1 }.each { |title, points| add_story(project, title, points:) }
      get project_path(project)
      expect(panel_text("Current")).to include("Traer lo que cabe 2 historias del Backlog · 8 puntos")
      press("Traer lo que cabe")

      expect(notice).to include("Entraron 2 historias a Current.")
      expect(titles(project, "current")).to eq(%w[Uno Dos])
      expect(panel_text("Current")).not_to include("Traer lo que cabe")
    end

    it "puts back what it brought, each in its place of the Backlog, with one Deshacer" do
      { "Uno" => 5, "Dos" => 3, "Tres" => 1 }.each { |title, points| add_story(project, title, points:) }
      get project_path(project)
      press("Traer lo que cabe")
      form = page.at_css("#notice form")
      submit(form, { _method: "patch", ids: form.css("input[name='ids[]']").map { |input| input["value"] } })

      expect(notice).to start_with("Volvieron 2 historias a como estaban.")
      expect(titles(project, "backlog")).to eq(%w[Uno Dos Tres])
      expect(titles(project, "current")).to be_empty
    end

    it "still offers Deshacer for what it brought when a story changed meanwhile, and counts that one" do
      _, second, _ = %w[Uno Dos Tres].map { |title| add_story(project, title, points: 2) }
      get project_path(project)
      read_before = Board.new(project, today: Date.current).tap(&:fitting)
      run(:Archive, second.id)
      allow(Board).to receive(:new).and_invoke(->(*, **) { read_before }, Board.method(:new))
      press("Traer lo que cabe")

      expect(notice).to start_with("Entraron 2 historias a Current. 1 historia se quedó como estaba")
      expect(titles(project, "current")).to eq(%w[Uno Tres])
      expect(page.css("#notice form input[name='ids[]']").size).to eq(2)
    end

    it "offers no Deshacer when what it offered no longer fits" do
      story = add_story(project, "Uno", points: 5)
      get project_path(project)
      run(:Move, story.id, to: "icebox", place: :top)
      press("Traer lo que cabe")

      expect(notice).to start_with("Entraron 0 historias a Current.")
      expect(page.at_css("#notice form")).to be_nil
    end

    it "keeps a story in the panel where it was dropped, with or without points" do
      bug = add_story(project, "Se cae al pagar", type: "bug", points: nil, panel: "icebox")
      %w[backlog current backlog].each do |list|
        get project_path(project)
        patch move_story_path(bug), params: { list:, place: "top" }, headers: { "Referer" => project_url(project) }
        follow_redirect!
        expect(panel(list.capitalize).at_css("#story-#{bug.id}")).to be_present
      end
    end

    it "reorders what is in progress, and says it" do
      first, second = %w[Uno Dos].map { |title| take(add_story(project, title), "start") }
      get project_path(project)
      patch move_story_path(first), params: { list: "current", place: "top" }, headers: { "Referer" => project_url(project) }
      follow_redirect!

      expect(titles(project, "current")).to eq([ first.title, second.title ])
      expect(notice).to include("cambió de lugar.")
    end

    it "sends work in progress back to the Backlog without starting, and one undo returns it" do
      story = take(add_story(project), "start", "finish")
      get project_path(project)
      patch move_story_path(story), params: { list: "backlog", place: "top" }, headers: { "Referer" => project_url(project) }
      follow_redirect!
      expect(notice).to include("regresó al Backlog, sin empezar.")
      expect(story.reload.state).to eq("unstarted")

      press("Deshacer")
      expect(story.reload).to have_attributes(state: "finished", list: "current")
    end

    it "draws an iteration of the Backlog as one bar of its planned points against the velocity" do
      add_story(project, points: 5)
      get project_path(project)

      bar = panel("Backlog").at_css(".pace svg")
      expect(bar["viewBox"]).to eq("0 0 8 1")
      expect(bar.css("rect").map { |part| [ part["class"], part["width"] ] }).to eq([ %w[pace-room 8], %w[pace-planned 5] ])
    end

    it "offers the same Start on every story of the plan" do
      stories = [ add_story(project, "Uno", panel: "current"), add_story(project, "Dos"), add_story(project, "Tres") ]
      get project_path(project)

      expect(stories.map { |story| row(story).at_css("button[aria-label='Start ##{story.number}']")["class"] }).to all(eq("step"))
    end
  end

  it "says where the owner left off in this project" do
    story = take(add_story(project, "Repetir el último pedido"), "start")
    get project_path(project)

    expect(page.at_css(".left-off").text.squish).to eq("Dónde me quedé: ##{story.number} · hoy 10:00")
    expect(page.at_css(".left-off")["href"]).to eq(page_of(story))
  end

  describe "the states" do
    let!(:story) { add_story(project, "Pagar con tarjeta guardada", panel: "icebox", points: nil) }

    it "go from an idea to Accepted without leaving the panel" do
      get project_path(project, open: story.id)
      press("3 puntos")
      expect(notice).to include("##{story.number} quedó en 3 puntos.", "Deshacer")
      patch move_story_path(story), params: { list: "backlog", place: "end" }, headers: { "Referer" => project_url(project, open: story.id) }
      follow_redirect!
      expect(notice).to include("pasó al Backlog.")
      get page.at_css("#open-#{story.id} .story-close")["href"]
      expect(panel_text("Icebox")).not_to include(story.title)

      %w[Start Finish Deliver].each { |step| press("#{step} ##{story.number}") }
      expect(row(story).text.squish).to end_with("Accept Reject")

      press("Accept ##{story.number}")
      expect(story.reload.state).to eq("accepted")
      expect(panel_text("Current")).to include("3 aceptados · 0 por terminar · caben 5 más", "Ver 1 aceptada · 3 puntos")
      expect(row(story)).to be_nil

      get page.at_css(".accepted-toggle")["href"]
      expect(row(story).text).to include(story.title)
    end

    it "has no next step on the ideas of the Icebox, with or without points, closed or open" do
      estimated = add_story(project, "Con puntos", panel: "icebox")
      [ project_path(project), project_path(project, open: "#{story.id},#{estimated.id}") ].each do |path|
        get path
        expect([ story, estimated ].flat_map { |idea| row(idea).css("button:not(.point):not(.number-copy)").to_a }).to be_empty
      end

      expect(row(story)["data-needs-points"]).not_to be_nil
      expect(row(estimated)["data-needs-points"]).to be_nil
    end

    it "estimates a feature without points from its closed row, and shows the points in the same column as the plan" do
      estimated = add_story(project, "Con puntos", panel: "icebox", points: 5)
      get project_path(project)

      expect(row(estimated).at_css(".row-points")["aria-label"]).to eq("5 puntos")
      expect(row(estimated).css(".point")).to be_empty
      expect(row(story).css(".row-actions .point").map { |point| point["title"] }).to eq(%w[1 2 3 5 8])
      expect(row(story).css(".row-actions .point .points-glyph").map { |glyph| glyph.css("rect").size }).to eq([ 1, 2, 3, 4, 5 ])

      press("2 puntos", inside: row(story))
      expect(notice).to include("##{story.number} quedó en 2 puntos.")
      expect(row(story).at_css(".row-points")["aria-label"]).to eq("2 puntos")
      expect(row(story).css(".point")).to be_empty
    end

    it "keeps the 0 of a story that got it when the scale had one, until it is estimated again, and undoing returns it" do
      story.update_columns(estimate: 0)
      get project_path(project, open: story.id)
      zero = page.at_css("#open-#{story.id} .point[aria-pressed=true]")
      expect([ zero.text, zero["disabled"] ]).to eq([ "0", "disabled" ])

      estimated = run(:Estimate, story.id, points: 3).value!
      run(:Undo, estimated.id)
      expect(story.reload.estimate).to eq(0)
      run(:Move, story.id, to: "backlog", place: :end)
      expect(story.reload).to have_attributes(list: "backlog", estimate: 0)
    end

    it "leaves the points of an open feature to its panel" do
      get project_path(project, open: story.id)

      expect(row(story).css(".point")).to be_empty
      expect(page.at_css("#open-#{story.id}").css(".point").size).to eq(5)
    end

    it "takes an idea to its place with its points, and one undo returns both" do
      first, last = %w[Uno Dos].map { |title| add_story(project, title) }
      get project_path(project)
      patch move_story_path(story), params: { list: "backlog", place: first.id, points: 2 }, headers: { "Referer" => project_url(project) }
      follow_redirect!

      expect(titles(project, "backlog")).to eq([ first.title, story.title, last.title ])
      expect(story.reload.estimate).to eq(2)
      expect(story.events.last(1).map(&:kind)).to eq([ "moved" ])

      press("Deshacer")
      expect(story.reload).to have_attributes(list: "icebox", estimate: nil)
    end

    it "says how much is in progress when none of it has points" do
      take(add_story(project, "Se cae al pagar", type: "bug", points: nil), "start")
      get project_path(project)
      expect(panel_text("Current")).to include("1 en curso · 0 por terminar · caben 8 más")

      take(add_story(project, "Con puntos", points: 3), "start")
      get project_path(project)
      expect(panel_text("Current")).not_to include("en curso")
    end

    it "asks for a reason to reject, and shows it until the next Finish" do
      run(:Estimate, story.id, points: 3)
      take(story, "start", "finish", "deliver")
      get project_path(project)
      get row(story).at_css("a[aria-label='Reject ##{story.number}']")["href"]
      expect(page.at_css("#open-#{story.id} .story-state").text).to eq("Delivered")
      submit(page.at_css("form.reject"), { _method: "patch", step: "reject", reason: "No deja elegir otra tarjeta." })

      expect(notice).to include("regresó a Started con tu razón.")
      expect(row(story).text.squish).to include("Rechazada: No deja elegir otra tarjeta. Finish")
      expect(page.at_css("form.reject")).to be_nil

      press("Finish ##{story.number}")
      expect(row(story).text).not_to include("Rechazada")
    end

    it "undoes the last change from its notice" do
      get project_path(project, open: story.id)
      press("5 puntos")
      press("Deshacer")

      expect(notice).to include("quedó como antes.")
      expect(story.reload.estimate).to be_nil
    end

    it "says so when another window already changed the story" do
      run(:Move, story.id, to: "backlog", place: :end, points: 3)
      get project_path(project)
      take(story, "start")
      press("Start ##{story.number}")

      expect(notice).to include("Esta historia ya cambió.")
      expect(row(story).at_css("button[aria-label='Finish ##{story.number}']")).to be_present
    end
  end

  describe "an open story" do
    let!(:story) { add_story(project, "Repetir el último pedido") }

    before { get project_path(project, open: story.id) }

    it "opens with its title and closes with its Cerrar, beside others" do
      other = add_story(project, "Otra")
      get project_path(project, open: story.id)
      get row(other).at_css(".row-title")["href"]
      expect(page.css(".story").size).to eq(2)

      get page.at_css("#open-#{story.id} .story-close")["href"]
      expect(page.css(".story").map { |open| open["id"] }).to eq([ "open-#{other.id}" ])
    end

    it "is one stop for the keyboard and a screen reader when closed: its title, which says it opens" do
      other = add_story(project, "Otra")
      get project_path(project)
      title = row(other).at_css(".row-title")

      expect(title.text.squish).to eq("##{other.number}Otra")
      expect(title["aria-expanded"]).to eq("false")
      expect(row(other).css("a").map { it["class"] }).to eq([ "row-title" ])
    end

    it "keeps the full page one click away" do
      expect(row(story).at_css("a.open-big[href='#{page_of(story)}']")["aria-label"]).to eq("Abrir en grande")
    end

    it "stays open after each change" do
      press("5 puntos", inside: page.at_css("#open-#{story.id}"))
      expect(page.at_css("#open-#{story.id} [aria-pressed=true]").text).to eq("5")
      press("Start ##{story.number}")

      expect(page.at_css("#open-#{story.id}")).to be_present
    end

    it "says nothing when it already has those points" do
      expect { press("#{story.estimate} puntos", inside: page.at_css("#open-#{story.id}")) }.not_to change(Event, :count)

      expect(notice).to be_empty
    end

    it "goes back to being a bug without a new event" do
      run(:ChangeType, story.id, type: "bug")
      type = -> { page.at_css("#type-#{story.id}").ancestors("form").first }
      submit(type.call, { _method: "patch", type: "feature" })
      expect { submit(type.call, { _method: "patch", type: "bug" }) }.not_to change(Event, :count)

      expect(page.at_css("#type-#{story.id} [selected]")["value"]).to eq("bug")
    end

    it "says in the place of the points that a bug or a chore does not count toward velocity" do
      data = -> { page.at_css("#open-#{story.id} .story-facts") }
      expect(data.call.text).not_to include("no cuentan en la velocidad")

      %w[bug chore].each do |type|
        submit(page.at_css("#type-#{story.id}").ancestors("form").first, { _method: "patch", type: })
        expect(data.call.at_css(".points")).to be_nil
        expect(data.call.at_css(".label").text).to eq("Un bug o un chore no llevan puntos: no cuentan en la velocidad.")
      end
    end

    it "asks for points when a bug of the plan becomes a feature" do
      type = -> { page.at_css("#type-#{story.id}").ancestors("form").first }
      submit(type.call, { _method: "patch", type: "bug" })
      expect(story.reload).to have_attributes(story_type: "bug", estimate: nil)

      submit(type.call, { _method: "patch", type: "feature" })
      expect(notice).to include("Una feature del plan necesita puntos")
      press("2 puntos", inside: page.at_css("#open-#{story.id}"))
      expect(story.reload).to have_attributes(story_type: "feature", estimate: 2)
    end

    it "keeps dated notes and lets them be corrected" do
      submit(page.at_css(".note-form"), { body: "Falta el caso de un producto agotado." })
      expect(page.at_css("[data-notice-emptied-value]")["data-notice-emptied-value"]).to eq(page.at_css(".note-form")["id"])
      expect(page.at_css("#open-#{story.id} .note").text.squish).to start_with("hoy 10:00 Falta el caso de un producto agotado.")

      submit(page.at_css(".note-correct form"), { _method: "patch", was: "Falta el caso de un producto agotado.", body: "Falta el producto agotado." })
      expect(story.notes.map(&:body)).to eq([ "Falta el producto agotado." ])
      expect(story.events.last.kind).to eq("note_corrected")
    end

    it "keeps the same form open when a note was corrected in another window" do
      run(:WriteNote, story.id, body: "original")
      get project_path(project, open: story.id)
      form = page.at_css(".note-correct form")
      id = page.at_css(".note-correct")["id"]
      travel 1.second
      run(:CorrectNote, story.notes.first.id, body: "otra", was: "original")
      submit(form, { _method: "patch", was: "original", body: "mía", version: form.at_css("[name=version]")["value"] })

      expect(notice).to include("Este texto cambió en otra ventana.")
      expect(page.at_css(".note-correct[open]")["id"]).to eq(id)
    end

    it "waits for what a sentence says, without Start, until it is removed" do
      submit(page.at_css("#block-#{story.id}"), { reason: "Espera a Infraestructura" })
      expect(notice).to include("quedó bloqueada.")
      expect(page.at_css("[data-notice-emptied-value]")["data-notice-emptied-value"]).to eq("block-#{story.id}")

      get project_path(project)
      expect(row(story).at_css(".blocked").text.squish).to eq("Sin Start · Espera a Infraestructura")
      expect(row(story).css("button")).to be_empty

      get page_of(story)
      press("Quitar el bloqueo: Espera a Infraestructura")
      expect(page.at_css(".history").text.squish).to include("Ya no espera: Espera a Infraestructura", "Bloqueada: Espera a Infraestructura")
      expect(page.css("button").map(&:text)).to include("Start")
    end

    it "marks where the owner left off only in the story that the strip names" do
      other = take(add_story(project, "Otra"), "start")
      run(:WriteNote, other.id, body: "Antes", now: BoardHelper::THURSDAY - 1.hour)
      take(story, "start")
      run(:WriteNote, story.id, body: "Falta el caso vacío.", now: BoardHelper::THURSDAY + 1.hour)
      get project_path(project, open: "#{story.id},#{other.id}")

      expect(page.at_css("#open-#{story.id} .note").text.squish).to start_with("Dónde me quedé hoy 11:00 Falta el caso vacío.")
      expect(page.at_css("#open-#{other.id} .note").text).not_to include("Dónde me quedé")
      expect(page.at_css("#open-#{story.id} .story-left-off").text.squish).to eq("Dónde me quedé hoy 11:00 · «Falta el caso vacío.»")
      expect(page.at_css("#open-#{other.id} .story-left-off")).to be_nil
      get page_of(other)
      expect(page.at_css(".strip .left-off").text.squish).to eq("Dónde me quedé: ##{story.number} · hoy 11:00")
    end

    it "says the points Current has open, and nothing against the velocity once they pass it" do
      add_story(project, "Grande", panel: "current", points: 8)
      add_story(project, "Otra", panel: "current", points: 3)
      get project_path(project)

      expect(panel("Current").at_css(".band-points").text).to eq("11 por terminar")
    end

    it "says what was accepted, what is open and how many more points fit" do
      take(add_story(project, "Hecha", panel: "current", points: 3), "start", "finish", "deliver", "accept")
      add_story(project, "Otra", panel: "current", points: 2)
      get project_path(project)

      expect(panel("Current").at_css(".band-points").text).to eq("3 aceptados · 2 por terminar · caben 3 más")
    end

    it "draws Current as one bar, each part as long as its points, with the room after them" do
      take(add_story(project, "Hecha", panel: "current", points: 3), "start", "finish", "deliver", "accept")
      add_story(project, "Otra", panel: "current", points: 2)
      get project_path(project)

      bar = panel("Current").at_css(".pace svg")
      expect(bar["viewBox"]).to eq("0 0 8 1")
      expect(bar.css("rect").map { |part| [ part["class"], part["x"], part["width"] ] })
        .to eq([ %w[pace-room 0 8], %w[pace-accepted 0 3], %w[pace-planned 3 2] ])
    end

    it "says why the iteration after an overfull Current has no story of its own" do
      other = create_project(name: "Otro", starting_velocity: 8)
      add_story(other, "Grande", panel: "current", points: 8)
      add_story(other, "Otra", panel: "current", points: 5)
      add_story(other, "Una más", panel: "current", points: 2)
      next_one = add_story(other, "Siguiente", panel: "backlog", points: 3)
      get project_path(other)

      expect(panel_text("Backlog")).to start_with("Backlog Velocidad 8 + Agregar × Iteración 3")
      expect(panel_text("Backlog")).to include(
        "La Iteración 2 no tiene historias que terminen ahí: sus puntos son de lo que Current tiene sobre la velocidad y de ##{next_one.number}."
      )
    end

    it "only warns when a story in progress is blocked" do
      take(story, "start")
      run(:Block, story.id, reason: "Falta la contraseña")
      get project_path(project)

      expect(row(story).at_css(".blocked").text).to include("Falta la contraseña")
      press("Finish ##{story.number}")
      expect(story.reload.state).to eq("finished")
    end

    it "goes to the top in one step, which is offered only when it is more than one place away" do
      second, third = %w[Segunda Tercera].map { |title| add_story(project, title) }
      get page_of(second)
      expect(page.css("button").map { it["aria-label"] }).not_to include("Hasta arriba ##{second.number}")
      get page_of(third)
      expect(page.css("button").map { it["aria-label"] }).to include("Hasta arriba ##{third.number}")

      press("Hasta arriba ##{third.number}")
      expect(titles(project, "backlog")).to eq([ "Tercera", "Repetir el último pedido", "Segunda" ])
    end

    it "offers its #N to copy the address of its page, open in its panel and on its page" do
      [ project_path(project, open: story.id), page_of(story) ].each do |path|
        get path
        number = page.at_css("button.number-copy")

        expect([ number.text, number["aria-label"], number["data-copy-link-path-value"] ])
          .to eq([ "##{story.number}", "Copiar el enlace de ##{story.number}", page_of(story) ])
      end
    end

    it "shows its title once on its own page, and it is edited there" do
      get page_of(story)

      expect(page.css("main textarea[aria-label='Título']").size).to eq(1)
      expect(page.at_css(".story-page-head textarea").text.strip).to eq(story.title)
    end

    it "goes up and down one place, and back to the Icebox" do
      last = add_story(project, "Al final")
      get page_of(last)
      press("Subir ##{last.number}")
      expect(titles(project, "backlog")).to eq([ "Al final", "Repetir el último pedido" ])
      press("Bajar ##{last.number}")
      expect(titles(project, "backlog").last).to eq("Al final")

      press("Regresar al Icebox")
      expect(titles(project, "icebox")).to eq([ "Al final" ])
    end

    it "keeps each list in its place, so a second click where the first went does not move it again" do
      idea = add_story(project, "Idea", panel: "icebox", points: 2)
      get page_of(idea)
      slots = -> { page.at_css(".toolbar").css(".tool").first(6).map { it["aria-label"] } }
      expect(slots.call).to eq([ "Pasar a Current", "Mandar al Backlog", "En el Icebox", nil, nil, nil ])

      press("Pasar a Current")
      expect(slots.call).to eq([ "En Current", "Mandar al Backlog", "Regresar al Icebox", nil, nil, nil ])
      expect(page.at_css(".toolbar [aria-current]")["aria-label"]).to eq("En Current")
      expect(page.at_css(".toolbar").css("button").map { it["aria-label"] }).not_to include("En Current")
    end

    it "keeps the ways up and down in their places, so a second click on Hasta arriba never moves it down" do
      add_story(project, "Segunda")
      third = add_story(project, "Tercera")
      get page_of(third)
      ways = -> { page.at_css(".toolbar").css(".tool")[3, 3].map { it.name } }
      expect(ways.call).to eq(%w[button button span])

      press("Hasta arriba ##{third.number}")
      expect(ways.call).to eq(%w[span span button])
    end

    it "greys the ways up and down at the edges of its state in Current, where they would not move it" do
      add_story(project, "Nueva", panel: "current")
      started = take(add_story(project, "Empezada", panel: "current"), "start")
      get page_of(Story.find_by!(title: "Nueva"))
      ways = -> { page.at_css(".toolbar").css(".tool")[3, 3].map { it.name } }
      expect(ways.call).to eq(%w[span span span])

      get page_of(started)
      expect(ways.call).to eq(%w[span span span])
    end

    it "offers only the Icebox to a feature without points, and says what it needs" do
      idea = add_story(project, "Sin puntos", panel: "icebox", points: nil)
      get page_of(idea)

      expect(page.at_css(".toolbar").css("button:not(.menu-item)").map { it["aria-label"] }).to eq([])
      said = page.at_css(".toolbar").css(".tool-off[role=img]")
      expect(said.map { it["aria-label"] }).to eq([ "Pasar a Current: elige sus puntos antes", "Mandar al Backlog: elige sus puntos antes" ])
      expect(said.map { it["tabindex"] }).to all(eq("0"))
    end

    it "keeps Archivar and the other projects apart from the moves, in the ⋯" do
      create_project(name: "Tienda en línea")
      get project_path(project, open: story.id)

      menu = page.at_css("#open-#{story.id} details.menu")
      expect(menu.css("button").map { it.text.squish }).to eq([ "Archivar", "Pasar a Tienda en línea" ])
      expect(page.at_css("#open-#{story.id} .toolbar > form button[aria-label^='Archivar']")).to be_nil
    end

    it "leaves the panels when it is archived, and comes back" do
      press("Archivar ##{story.number}")
      expect(row(story)).to be_nil

      get page_of(story)
      press("Restaurar")
      get project_path(project)
      expect(row(story)).to be_present
    end
  end

  # Turbo draws the whole page again, and loses what is being written in it, when the answer to a form
  # has another address and the form does not say that it replaces the same page.
  it "replaces the page in place after every form" do
    delivered, planned = take(add_story(project), "start", "finish", "deliver"), add_story(project)
    run(:WriteNote, planned.id, body: "Una nota")
    open = { open: "#{delivered.id},#{planned.id}", rejecting: delivered.id }

    [ project_path(project, adding: "icebox", **open), root_path(open), page_of(planned) ].each do |path|
      get path
      forms = page.css("main form")
      expect(forms.size).to be > 5
      expect(forms.reject { |form| form["data-turbo-action"] == "replace" }.map { |form| form["action"] }).to be_empty
    end
  end

  it "names the story that each button changes, so an unsaved note can stop it" do
    story = add_story(project)
    get page_of(story)

    [ start_story_path(story), archive_story_path(story), move_story_path(story) ].each do |path|
      form = page.at_css("form[action='#{path}']")
      expect(page.at_css("#note-text-#{form["data-changes-story"]}")).to be_present
    end
  end

  it "names the panel that each button closes, so a new story being written in it can stop it" do
    get project_path(project, adding: "backlog")

    closing = page.css("[data-hides]").map { |button| button["data-hides"] }.tally
    expect(closing["#panel-backlog"]).to eq(2)
    expect(page.at_css("#panel-backlog #add-title-backlog")).to be_present
  end

  it "marks the panels that are in view only for now, so what is written in them can stop the link that takes them away" do
    project.update!(open_panels: %w[current])
    get project_path(project, adding: "backlog", focus: "epics")

    expect(page.css("main .panel[data-passing]").map { |section| section["id"] }).to eq(%w[panel-backlog panel-epics])
  end

  describe "a text that saves on its own" do
    let!(:story) { add_story(project, "Título") }

    def save(**fields) = patch(story_path(story), params: fields, as: :json)

    it "answers with the text as it was saved" do
      save(field: "title", text: " Otro  título ", was: "Título")

      expect(response.parsed_body).to eq("text" => "Otro título")
    end

    it "explains why it did not save" do
      save(field: "description", text: "mío", was: "otro comienzo")

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body["message"]).to include("cambió en otra ventana")
      expect(story.reload.description).to eq("")
    end

    it "cannot change anything else" do
      save(field: "state", text: "accepted", was: "unstarted")

      expect(response).to have_http_status(:unprocessable_content)
      expect(story.reload.state).to eq("unstarted")
    end
  end

  describe "the full page" do
    it "tells the history, newest first, with the reason of a Reject" do
      story = take(add_story(project), "start", "finish", "deliver", "reject")
      get page_of(story)

      expect(page.css(".history li > span").map(&:text)).to eq(
        [ "Reject: Falta el caso vacío.", "Deliver", "Finish", "Start", "Creada en el Backlog" ]
      )
      expect(page.at_css("title").text).to eq("#{story.project.name} ##{story.number} · unpivotal")
      expect(page.at_css(".facts-page").text.squish).to match(/Iteración\s?1 · 7–13 dic/)
    end
  end

  it "writes what the owner typed as text, never as markup" do
    story = add_story(project, "<script>alert(1)</script>", description: "</textarea><img src=x onerror=alert(1)>")
    run(:WriteNote, story.id, body: "<b>nota</b>")
    get project_path(project, open: story.id)

    expect(page.at_css("#open-#{story.id}").css("script, img, b")).to be_empty
    expect(page.at_css("#description-#{story.id}").text).to include("</textarea><img src=x")
  end

  it "returns to the project and never to another site" do
    story = add_story(project)
    [ "http://malo.ejemplo/proyectos", "http://www.example.com//malo.ejemplo", "no es una dirección" ].each do |referer|
      patch archive_story_path(story), headers: { "Referer" => referer }
      expect(response).to redirect_to(root_path)
    end
  end
end
