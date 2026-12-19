require "rails_helper"

RSpec.describe "The sections of an open story", type: :request do
  let(:project) { create_project(starting_velocity: 8) }
  let!(:story) { add_story(project, "Repetir el último pedido") }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def headings(within) = within.css(".story-heading").map { it.text.squish }
  def sections = page.css("#open-#{story.id} .story-section")

  it "shows its section headings in Tracker's order, in its panel and on its page" do
    get project_path(project, open: story.id)
    expect(headings(page.at_css("#open-#{story.id}"))).to eq(%w[Bloqueos Descripción Etiquetas Tareas Notas Historial])

    get page_of(story)
    expect(headings(page.at_css(".story-page-body"))).to eq(%w[Bloqueos Descripción Imágenes Etiquetas Tareas Notas])
  end

  it "counts in the tasks heading the done ones out of all" do
    run(:AddTasks, story.id, text: "[x] Mostrar el último pedido\n[x] Copiarlo al carrito\nAvisar si se agotó\nGuardar el total\nProbarlo")
    get project_path(project, open: story.id)

    expect(page.at_css("#open-#{story.id} .task-head").text.squish).to eq("Tareas (2/5)")
  end

  it "shows only the heading and the add control of each section while the story is empty" do
    get project_path(project, open: story.id)
    empty = sections.reject { it.at_css(".story-heading").text == "Historial" }

    expect(empty.map { it.text.squish }).to eq([
      "Bloqueos Agregar bloqueo",
      "Descripción",
      "Etiquetas",
      "Tareas Agregar tarea Una por línea; Agregar las guarda. Una lista pegada, con - o [x], también sirve.",
      "Notas Aprendizaje"
    ])
    expect(empty.map { it.css("input[type=text], textarea").size }).to all(eq(1))
  end

  it "shows the last three events of the history, and leads to the page for all of them" do
    run(:Estimate, story.id, points: 5)
    run(:WriteNote, story.id, body: "Falta el caso vacío.")
    run(:AddTasks, story.id, text: "Probarlo")
    get project_path(project, open: story.id)

    history = sections.last
    expect(history.css(".history li").size).to eq(3)
    expect(history.at_css(".history-all")["href"]).to eq(page_of(story, anchor: "history"))
  end
end
