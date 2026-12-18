require "rails_helper"

RSpec.describe "An empty panel", type: :request do
  let(:project) { create_project(starting_velocity: 8) }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def empty_part(name) = panel(name).at_css(".panel-empty")

  def drawing(name) = empty_part(name).at_css(".empty-drawing[aria-hidden=true]")["data-drawing"]

  def open_panels(*panels)
    project.update!(open_panels: panels)
    get project_path(project)
  end

  it "says what lives in Current and the Backlog, under the place of its drawing" do
    open_panels("current", "backlog")

    expect(empty_part("Current").text.squish).to eq("Aquí va lo que decidiste hacer esta semana. Arrastra una historia, o empiézala desde donde está.")
    expect(empty_part("Backlog").text.squish).to eq("Aquí va lo que sigue después de esta semana, en orden. Arrastra una idea del Icebox.")
    expect([ drawing("Current"), drawing("Backlog") ]).to eq(%w[current backlog])
  end

  it "starts a new project in the Icebox, under the place of its drawing, with its button" do
    open_panels("icebox")

    expect(empty_part("Icebox").text.squish).to eq("Empieza aquí. Anota tu primera idea; una línea basta. Agregar historia")
    expect(drawing("Icebox")).to eq("icebox")
  end

  it "says what lives in the Icebox once the plan has stories and it has none" do
    add_story(project, "Pagar con tarjeta")
    open_panels("icebox")

    expect(empty_part("Icebox").text.squish).to eq("Sin ideas guardadas. Aquí van las que aún no tienen lugar en el plan.")
    expect(drawing("Icebox")).to eq("icebox")
  end

  it "says what lives in Done, Bloqueadas and Etiquetas, under the place of each drawing" do
    open_panels("done", "blocked", "labels")

    expect(empty_part("Done").text.squish).to eq("Aquí queda lo aceptado en iteraciones anteriores, de la más reciente hacia atrás.")
    expect(empty_part("Bloqueadas").text.squish).to eq("Nada espera. Aquí aparece lo que no puede empezar hasta que algo termine.")
    expect(empty_part("Etiquetas").text.squish).to eq("Sin etiquetas todavía. Agrégalas en los detalles de una historia.")
    expect([ drawing("Done"), drawing("Bloqueadas"), drawing("Etiquetas") ]).to eq(%w[done blocked labels])
  end

  it "says what an epic is for, and keeps the button for the first one" do
    open_panels("epics")

    expect(empty_part("Epics").text.squish).to eq("Un epic junta historias que van juntas, y dice cuánto llevan y cuándo terminarían. Crear el primer epic")
    expect(drawing("Epics")).to eq("epics")
  end

  it "says where a search looked when it finds nothing" do
    get project_path(project)
    submit(page.at_css("form.search"), page.css("form.search input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }.merge("text" => "inexistente"))

    expect(empty_part("Búsqueda").text.squish).to start_with("Nada con esas palabras.")
    expect(drawing("Búsqueda")).to eq("search")
  end

  it "shows no empty sentence in a panel with stories" do
    add_story(project, "Esta semana", panel: "current")
    add_story(project, "Después")
    add_story(project, "Algún día", panel: "icebox", points: nil)
    open_panels("current", "backlog", "icebox")

    expect(%w[Current Backlog Icebox].map { |name| empty_part(name) }).to all(be_nil)
  end
end
