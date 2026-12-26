require "rails_helper"

# The project began on 16 nov, so this week (7–13 dic) is iteration 4.
RSpec.describe "The Done panel", type: :request do
  let(:project) { create_project(began_on: Date.new(2026, 11, 16), starting_velocity: 8) }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def accept(title, on:, points: 3)
    take(add_story(project, title, points:), "start", "finish", "deliver", "accept", now: on.in_time_zone.change(hour: 10))
  end

  def open_done
    get project_path(project)
    press("Panel Done", inside: page.at_css(".sidebar"))
  end

  def bands = panel("Done").css(".band").map { |band| band.text.squish }

  it "shows what was accepted in earlier iterations, the latest first, with the numbers of the Backlog" do
    accept("Entrar con correo", on: Date.new(2026, 11, 18), points: 5)
    accept("Ver el menú", on: Date.new(2026, 11, 30), points: 5)
    accept("Agregar al carrito", on: Date.new(2026, 12, 2))
    open_done

    expect(bands).to eq([ "Iteración 3 30 nov–6 dic 8 aceptados", "Iteración 1 16–22 nov 5 aceptados" ])
    expect(panel_text("Done")).to match(/Iteración 3 .*Ver el menú.*Agregar al carrito.*Iteración 1 .*Entrar con correo/)
  end

  it "leaves out what was accepted this week, which is in Current, and what was archived" do
    accept("Esta semana", on: Date.new(2026, 12, 8))
    run(:Archive, accept("Archivada", on: Date.new(2026, 12, 1)).id)
    open_done

    expect(panel_text("Done")).not_to include("Esta semana", "Archivada")
    expect(panel_text("Done")).to include("Aquí queda lo aceptado en iteraciones anteriores")
  end

  it "says that what was accepted this week is in Current, and leads to it unfolded" do
    story = accept("Esta semana", on: Date.new(2026, 12, 8))
    open_done
    expect(panel_text("Done")).to include("Lo aceptado esta semana (1 historia) sigue en Current")

    get panel("Done").at_css(".done-this-week a")["href"]
    expect(panel("Current").at_css("#story-#{story.id}")).to be_present
  end

  it "offers no link to a Current that is closed" do
    accept("Esta semana", on: Date.new(2026, 12, 8))
    open_done
    press("Cerrar Current")

    expect(panel("Done").at_css(".done-this-week a")).to be_nil
  end

  it "stops at twelve iterations, and sends what came before to the summary of its week" do
    accept("En la duodécima", on: Date.new(2026, 9, 14))
    accept("Antes de ellas", on: Date.new(2026, 9, 10))
    open_done

    expect(panel_text("Done")).to include("En la duodécima")
    expect(panel_text("Done")).not_to include("Antes de ellas")
    expect(panel("Done").at_css("a[href*='summary']")["href"]).to include("week=2026-09-07")
  end

  it "counts stories when what was accepted had no points" do
    take(add_story(project, "Actualizar la pasarela", type: "chore", points: nil), "start", "finish", now: Date.new(2026, 12, 1).in_time_zone.change(hour: 10))
    open_done

    expect(bands).to eq([ "Iteración 3 30 nov–6 dic 1 historia aceptada" ])
  end

  it "is opened and closed from the sidebar, and the project remembers it" do
    open_done
    expect(project.reload.open_panels).to include("done")

    press("Cerrar Done")
    expect(panel("Done")).to be_nil
    expect(project.reload.open_panels).not_to include("done")
  end
end
