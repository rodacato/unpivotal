require "rails_helper"

RSpec.describe "The summary", type: :request do
  let(:thursday) { BoardHelper::THURSDAY }
  let(:wednesday) { thursday - 1.day }
  let(:tasks) { create_project(name: "Mis pendientes", space: "Empleo", began_on: Date.new(2026, 11, 2)) }
  let(:garden) { create_project(name: "Huerto", space: "Personal") }

  before do
    create_owner
    travel_to thursday
    log_in
  end

  def main = page.at_css("section.panel").text.squish
  def copied = page.at_css("textarea").text
  def periods = page.css(".period").to_h { |link| [ link.at_css("span").text, link.at_css(".period-fact").text ] }

  it "opens on the last day with something done before today" do
    take(add_story(tasks, "Documentar el flujo de altas"), "start", "finish", "deliver", "accept", now: wednesday)
    api = take(add_story(tasks, "Revisar el contrato del API", points: 2), "start", now: wednesday)
    run(:WriteNote, api.id, body: "Falta confirmar los códigos de error.", now: wednesday + 3.hours)
    take(api, "finish", now: thursday)
    get summary_path

    expect(main).to include("Ayer miércoles 9 dic", "Accepted 1 · 3 puntos", "Documentar el flujo de altas Mis pendientes")
    expect(main).to match(/Con avance 1 .*Revisar el contrato del API Nota de las 13:00: Falta confirmar los códigos de error\. Mis pendientes Start · Nota/)
    expect(main).not_to include("Finish")
    expect(periods).to include("Hoy, jueves 10" => "1 con avance", "Ayer, miércoles 9" => "1 aceptada · 1 con avance", "Martes 8" => "sin cambios", "Toda la semana" => "3 puntos")
  end

  it "shows Friday on a Monday, or the weekend if there was something" do
    story = take(add_story(tasks), "start", now: Time.zone.local(2026, 12, 4, 18))
    travel_to Time.zone.local(2026, 12, 7, 9)
    get summary_path
    expect(main).to start_with("Viernes 4 dic")

    take(story, "finish", now: Time.zone.local(2026, 12, 6, 23, 50))
    get summary_path
    expect(main).to start_with("Ayer domingo 6 dic")
  end

  it "leaves out what was undone, also on another day" do
    story = take(add_story(tasks), "start", now: thursday - 2.days)
    finished = run(:Finish, story.id, now: wednesday).value!
    run(:Undo, finished.id, now: thursday)
    get summary_path

    expect(main).to start_with("Martes 8 dic")
    expect(periods).to include("Ayer, miércoles 9" => "sin cambios")
  end

  it "groups a week by project, with what is still moving below" do
    last_week = Time.zone.local(2026, 12, 1, 12)
    take(add_story(tasks, "Actualizar el manual"), "start", "finish", "deliver", "accept", now: last_week)
    take(add_story(garden, "Regar", points: 2), "start", "finish", "deliver", "accept", now: last_week + 5.days)
    take(add_story(tasks, "Ordenar los permisos"), "start", now: last_week)
    get summary_path(semana: "2026-12-02")

    expect(main).to start_with("Semana pasada 30 nov–6 dic · 2 aceptadas · 5 puntos")
    expect(main).to match(/Huerto 1 aceptada · 2 puntos .*Regar Accepted el domingo 6 Mis pendientes 1 aceptada · 3 puntos .*Accepted el martes 1 Con avance 1 .*Ordenar los permisos/)
    expect(periods).to include("30 nov–6 dic" => "5 puntos", "Martes 1" => "1 aceptada · 1 con avance")
  end

  it "says what was still blocked when the day ended, and since when" do
    story = add_story(tasks, "Pedir accesos al ambiente de pruebas", type: "chore", points: nil)
    blocker = run(:Block, story.id, reason: "Espera a Infraestructura", now: thursday - 2.days).value!.data["blocker_id"]
    run(:Unblock, blocker, now: thursday)

    get summary_path(dia: "2026-12-09")
    expect(main).to match(/Sigue bloqueada 1 .*Pedir accesos al ambiente de pruebas Espera a Infraestructura · desde el martes Mis pendientes Sin cambios este día/)
    expect(copied).to include("- ##{story.number} Pedir accesos al ambiente de pruebas (Mis pendientes): Espera a Infraestructura, desde el martes")
    expect(periods).to include("Martes 8" => "1 bloqueada", "Ayer, miércoles 9" => "sin cambios", "Hoy, jueves 10" => "1 con avance")

    get summary_path(dia: "2026-12-10")
    expect(main).to include("Desbloqueada")
    expect(main).not_to include("Sigue bloqueada")
  end

  it "says which story another waited for, until the day that one was accepted" do
    blocking = take(add_story(tasks, "Dar de alta el ambiente"), "start", "finish", "deliver", now: thursday - 3.days)
    story = add_story(tasks, "Pedir accesos al ambiente de pruebas", type: "chore", points: nil)
    run(:BlockBy, story.id, blocking_id: blocking.id, now: thursday - 2.days)
    run(:Accept, blocking.id, now: wednesday)

    get summary_path(dia: "2026-12-08")
    expect(main).to match(/Sigue bloqueada 1 .*Pedir accesos al ambiente de pruebas ##{blocking.number} · desde el martes/)

    get summary_path(dia: "2026-12-09")
    expect(main).not_to include("Sigue bloqueada")
  end

  it "keeps the spaces apart, on the page and in the copy" do
    take(add_story(tasks, "Documentar el flujo de altas"), "start", "finish", "deliver", "accept", now: wednesday)
    watering = take(add_story(garden, "Regar"), "start", now: wednesday)
    run(:WriteNote, watering.id, body: "Falta la manguera.\nY la llave.", now: wednesday)
    get summary_path(espacio: garden.space_id, dia: "2026-12-09")

    expect(response.body).not_to include("Documentar el flujo de altas")
    expect(periods).to include("Toda la semana" => "0 puntos")
    expect(copied).to eq(<<~TEXT.chomp)
      Ayer · miércoles 9 dic · Personal

      Con avance: 1
      - ##{watering.number} Regar (Huerto): Start · Nota
        10:00 Falta la manguera.
        Y la llave.
    TEXT
    expect(page.at_css("a.sidebar-space:contains('Empleo')")["href"]).to include("dia=2026-12-09", "espacio=#{tasks.space_id}")
  end

  it "keeps the notes of a story on the day it was accepted" do
    story = take(add_story(tasks), "start", "finish", "deliver", now: wednesday)
    run(:WriteNote, story.id, body: "Quedó con el límite en 50.", now: wednesday)
    take(story, "accept", now: wednesday)
    get summary_path

    expect(main).to match(/Accepted 1 · 3 puntos .*Nota de las 10:00: Quedó con el límite en 50\./)
    expect(copied).to include("(Mis pendientes)\n  10:00 Quedó con el límite en 50.")
  end

  it "tells another blocker of a story that was already blocked" do
    story = add_story(tasks)
    run(:Block, story.id, reason: "Uno", now: thursday - 3.days)
    run(:Block, story.id, reason: "Dos", now: wednesday)
    get summary_path

    expect(main).to match(/\AAyer miércoles 9 dic .*Con avance 1 .*Bloqueada Sigue bloqueada 1 .*Uno · Dos/)
    expect(main).not_to include("Sin cambios")
  end

  it "asks the database the same for one blocked story as for many" do
    blocked = ->(title) { run(:Block, add_story(tasks, title).id, reason: "Espera a #{title}", now: wednesday) }
    queries = lambda do
      count = 0
      ActiveSupport::Notifications.subscribed(->(*) { count += 1 }, "sql.active_record") { get summary_path }
      count
    end
    blocked.("Uno")
    get summary_path
    one = queries.call
    %w[Dos Tres Cuatro].each(&blocked)

    expect(queries.call).to eq(one)
    expect(main).to include("Espera a Uno", "Espera a Cuatro")
  end

  it "does not show every space when the one it names is gone" do
    take(add_story(tasks), "start", now: wednesday)

    [ summary_path(espacio: 0), root_path(espacio: 0) ].each do |path|
      get path
      expect(response).to have_http_status(:not_found)
    end
  end

  it "counts no progress for what an import did" do
    run(:Start, add_story(tasks).id, actor: Actor::IMPORT, now: wednesday)
    get summary_path

    expect(main).to include("Hoy jueves 10 dic", "Sin cambios este día.")
  end

  it "ignores a date that is not one or has not come" do
    [ { dia: "ayer" }, { dia: "2026-12-11" }, { semana: "2027-01-01" }, { semana: "2026-99-99" }, { dia: "9" * 200 }, { dia: "-9999-01-01" } ].each do |dates|
      get summary_path(dates)

      expect(response).to have_http_status(:ok)
      expect(main).to start_with("Hoy jueves 10 dic")
    end
  end
end
