require "rails_helper"

RSpec.describe "An open story laid out as story-open", type: :request do
  let(:project) { create_project(starting_velocity: 8) }
  let!(:story) { add_story(project, "Repetir el último pedido") }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def open_story = page.at_css("#open-#{story.id}")
  def tools = open_story.at_css(".toolbar")
  def facts = open_story.at_css(".story-facts")

  it "starts with the title in its row, between the arrow that folds it and the full page" do
    get project_path(project, open: story.id)

    expect(row(story).element_children.map { it["class"].split.first }).to eq(%w[row-arrow row-text tool row-actions row-select])
    expect(row(story).at_css(".row-text textarea[aria-label='Título']").text.strip).to eq("Repetir el último pedido")
  end

  it "shows its tool line with #N first and Cerrar last" do
    get project_path(project, open: story.id)

    expect(tools.element_children.first.text.squish).to eq("##{story.number}")
    expect(tools.element_children.first["class"]).to include("number-copy")
    expect(tools.element_children.last.text).to eq("Cerrar")
  end

  it "keeps the history and the menu of Archivar after the moves, the menu behind its own icon" do
    get project_path(project, open: story.id)

    groups = tools.css(".tool-group")
    expect(groups.first["aria-label"]).to eq("Mover")
    expect(groups.last.css("a, summary").map { it["aria-label"] }).to eq([ "Historial", "Archivar ##{story.number} o pasarla a otro proyecto" ])
  end

  it "folds the story with Cerrar, as its arrow does" do
    get project_path(project, open: story.id)
    close = tools.at_css("a.story-close")
    expect([ close["href"], close["data-closes-story"] ]).to eq([ row(story).at_css(".row-arrow")["href"], story.id.to_s ])

    get close["href"]
    expect(page.at_css("#open-#{story.id}")).to be_nil
  end

  it "shows the state in its ESTADO box, with the next action there and not in the row" do
    take(story, "start")
    get project_path(project, open: story.id)

    expect(open_story.at_css(".story-status").text.squish).to eq("Estado Finish Started")
    expect(row(story).css(".step")).to be_empty
  end

  it "says why it was rejected in its ESTADO box, once, in its panel and in My work" do
    take(story, "start", "finish", "deliver", "reject")
    [ project_path(project, open: story.id), root_path(open: story.id) ].each do |path|
      get path

      expect(open_story.at_css(".story-status .row-rejected").text.squish).to eq("Rechazada: Falta el caso vacío.")
      expect(page.css("#story-#{story.id} .row-rejected, #open-#{story.id} .row-rejected").size).to eq(1)
    end
  end

  it "says in Bloqueos what a blocked story waits for and that it has no Start" do
    run(:Block, story.id, reason: "Falta la contraseña")
    get project_path(project, open: story.id)

    expect(open_story.at_css(".blockers").text.squish).to include("Falta la contraseña", "Sin Start mientras siga bloqueada.")
  end

  it "shows the type, the points and the epic in their box, and who changed the story last" do
    run(:ChangeEpic, story.id, epic_id: project.epics.create!(name: "Pedidos", position: 1).id)
    run(:AddTasks, story.id, text: "Probarlo", now: BoardHelper::THURSDAY + 2.hours, actor: Actor.agent("claude", name: "Claude"))
    get project_path(project, open: story.id)

    expect(facts.css(".story-box-key").map(&:text)).to eq(%w[Tipo Puntos Epic])
    expect(facts.at_css("#type-#{story.id} [selected]").text).to eq("Feature")
    expect(facts.at_css("[aria-pressed=true]").text).to eq("3")
    expect(facts.at_css("#epic-#{story.id} [selected]").text).to eq("Pedidos")
    expect(facts.at_css(".story-box-foot").text).to eq("Actualizada: 10 dic, 12:00 · por Claude")
  end

  it "says the owner changed it last as ti" do
    get project_path(project, open: story.id)

    expect(facts.at_css(".story-box-foot").text).to eq("Actualizada: 10 dic, 10:00 · por ti")
  end

  it "gives a release its date in the box instead of points" do
    release = add_story(project, "Versión 1", type: "release", points: nil)
    get project_path(project, open: release.id)

    box = page.at_css("#open-#{release.id} .story-facts")
    expect(box.css(".story-box-key").map(&:text)).to eq(%w[Tipo Entrega])
    expect(box.at_css("input[type=date]")["id"]).to eq("release-on-#{release.id}")
  end

  it "has bars for Agregar bloqueo and Agregar tarea that hold their forms" do
    get project_path(project, open: story.id)

    bars = open_story.css("details.add-bar").map { [ it.at_css("> summary").text, it.at_css("> form")["id"] ] }
    expect(bars).to eq([ [ "Agregar bloqueo", "block-#{story.id}" ], [ "Agregar tarea", "tasks-of-#{story.id}" ] ])
  end
end
