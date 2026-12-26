require "rails_helper"

RSpec.describe "Weeks off", type: :request do
  let(:cafe) { create_project(starting_velocity: 8) }
  let(:garden) { create_project(name: "Huerto", space: "Personal", starting_velocity: 8) }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def mark_off(day)
    get settings_path
    submit(page.at_css(".week-off-new"), { day: })
  end

  def backlog_of(project)
    get project_path(project)
    panel_text("Backlog")
  end

  it "are marked in the settings with any day of the week, and kept by its Monday" do
    mark_off("2026-12-24")

    expect(notice).to include("la semana del 21 dic 2026 es libre en todos los proyectos")
    expect(page.css(".space-row .space-name").map(&:text)).to include("21–27 dic 2026")
    expect(WeekOff.mondays).to eq([ Date.new(2026, 12, 21) ])
  end

  it "push the plan of every project past them, and say so in the Backlog" do
    %w[Uno Dos].each { |title| add_story(cafe, title, points: 8) }
    add_story(garden, "Regar", points: 8)
    add_story(garden, "Podar", points: 8)
    mark_off("2026-12-14")

    expect(backlog_of(cafe)).to match(/Iteración 2 14–20 dic Semana libre.*Iteración 3 21–27 dic 8 de 8 planeados.*Uno.*Iteración 4 28 dic–3 ene 8 de 8 planeados.*Dos/)
    expect(backlog_of(garden)).to match(/Semana libre.*Regar.*Podar/)
  end

  it "count again once removed" do
    add_story(cafe, "Uno", points: 8)
    mark_off("2026-12-14")
    press("Quitar la semana del 14 dic 2026")

    expect(notice).to include("la semana del 14 dic 2026 vuelve a contar")
    expect(backlog_of(cafe)).to match(/Iteración 2 14–20 dic 8 de 8 planeados.*Uno/)
    expect(backlog_of(cafe)).not_to include("Semana libre")
  end

  it "leave the velocity out of a past week off, so a week at zero does not lower it" do
    project = create_project(name: "Recetario", space: "Personal", starting_velocity: 6)
    project.update!(began_on: Date.new(2026, 11, 2))
    take(add_story(project, "Una", points: 5), "start", "finish", "deliver", "accept", now: Time.zone.local(2026, 11, 12, 10))
    take(add_story(project, "Dos", points: 5), "start", "finish", "deliver", "accept", now: Time.zone.local(2026, 11, 26, 10))

    expect(Board.new(project.reload, today: Date.new(2026, 12, 10)).velocity.points).to eq(1)
    mark_off("2026-11-18")
    expect(Board.new(project.reload, today: Date.new(2026, 12, 10)).velocity.points).to eq(3)
  end

  it "refuse a day that is not a date, or one far outside any plan, and keep nothing" do
    [ "mañana", "-9999-01-01" ].each do |day|
      mark_off(day)
      expect(notice).to include("Elige un día de la semana")
    end
    expect(WeekOff.count).to eq(0)
  end

  it "names the year in which the week ends when it crosses New Year" do
    WeekOff.create!(starts_on: Date.new(2026, 12, 28))
    get settings_path

    expect(page.at_css("[aria-labelledby='weeks-off'] .space-name").text).to eq("28 dic–3 ene 2027")
  end

  it "are shown when all that arrives in them is a release" do
    project = create_project(name: "Recetario", space: "Personal")
    add_story(project, "Abrir a clientes", type: "release", points: nil)
    travel_to BoardHelper::THURSDAY
    WeekOff.create!(starts_on: Date.new(2026, 12, 14))

    expect(backlog_of(project)).to match(/14–20 dic.*Semana libre.*Abrir a clientes/)
  end
end
