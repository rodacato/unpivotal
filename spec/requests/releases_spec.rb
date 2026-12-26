require "rails_helper"

# This week is 7–13 dic, iteration 1. With a velocity of 8, the Backlog fills 14–20 dic and then 21–27 dic.
RSpec.describe "A release", type: :request do
  let(:project) { create_project(starting_velocity: 8) }
  let!(:first) { add_story(project, "Pagar con tarjeta", points: 5) }
  let!(:second) { add_story(project, "Guardar la tarjeta", points: 3) }
  let!(:third) { add_story(project, "Repetir el pedido", points: 3) }
  let!(:release) { add_story(project, "Abrir a clientes", type: "release", points: nil) }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def date(on) = run(:DateRelease, release.id, on:)

  def release_row
    get project_path(project)
    row(release).text.squish
  end

  it "says it is late, by how much, and the story that it waits for" do
    date(Date.new(2026, 12, 20))

    expect(release_row).to include("Entrega: Abrir a clientes · 20 dic",
                                   "Llegaría el 27 dic: la iteración 2 está llena y falta ##{third.number}", "1 semana tarde")
    expect(row(release).at_css(".release-late")).to be_present
  end

  it "says how late under its title, before why, so a narrow panel keeps the title whole" do
    date(Date.new(2026, 12, 20))
    get project_path(project)

    expect(row(release).css(".row-facts > *").map { |fact| fact["class"] }.first(2)).to eq([ "release-badge release-badge-late", "release-forecast release-late" ])
  end

  it "still says how late while it is open in its row" do
    date(Date.new(2026, 12, 20))
    get project_path(project, open: release.id)

    expect(row(release).at_css(".release-badge-late")&.text).to eq("1 semana tarde")
  end

  it "says it is on time, in a colour that is not the one of being late" do
    date(Date.new(2026, 12, 31))

    expect(release_row).to include("Llegaría el 27 dic", "A tiempo")
    expect(release_row).not_to include("tarde", "falta")
    expect(row(release).at_css(".release-late")).to be_nil
  end

  it "says when it would arrive without a date, and never that it is late" do
    expect(release_row).to include("Entrega: Abrir a clientes · sin fecha", "Llegaría el 27 dic")
    expect(row(release).at_css(".release-badge")).to be_nil
  end

  it "says that the iteration of its date is a week off, when it is" do
    WeekOff.create!(starts_on: Date.new(2026, 12, 14))
    date(Date.new(2026, 12, 16))

    expect(release_row).to include("la iteración 2 es libre y falta ##{third.number}", "2 semanas tarde")
  end

  it "says that its date passed, and names no iteration before this one" do
    date(Date.new(2026, 11, 20))

    expect(release_row).to include("Llegaría el 27 dic: la fecha ya pasó y falta ##{third.number}", "5 semanas tarde")
    expect(release_row).not_to include("la iteración")
  end

  it "gives on its page the day it would arrive, not an iteration" do
    get page_of(release)

    facts = page.css(".facts-page .fact").to_h { |fact| [ fact.at_css(".label")&.text.to_s, fact.text.squish ] }
    expect(facts["Llegada"]).to include("Llegaría el 27 dic")
    expect(facts).not_to have_key("Iteración")
  end

  it "names every blocked story above it" do
    run(:Block, first.id, reason: "Espera los precios")
    run(:BlockBy, second.id, blocking_id: third.id)

    expect(release_row).to include("##{first.number} bloqueada · ##{second.number} bloqueada")
  end

  it "is ready to accept with nothing open above, and goes straight to Accepted" do
    [ first, second, third ].each { |story| run(:Archive, story.id) }

    expect(release_row).to include("Lista para aceptar")
    press("Accept ##{release.number}")
    expect(release.reload.state).to eq("accepted")
  end

  it "shows no forecast while the project is paused" do
    date(Date.new(2026, 12, 20))
    project.pauses.create!(paused_on: Date.new(2026, 12, 9))

    expect(release_row).to include("Entrega: Abrir a clientes · 20 dic")
    expect(release_row).not_to include("Llegaría", "tarde")
  end

  describe "its date" do
    def date_field = page.at_css("#release-on-#{release.id}")

    def choose(text)
      get page_of(release)
      submit(date_field.ancestors("form").first, { _method: "patch", release_on: text })
    end

    it "is chosen on its page, and the history keeps each one" do
      choose("2026-12-20")
      choose("")

      expect(page.at_css(".history").text.squish).to include("Sin fecha de entrega", "Fecha de entrega: 20 dic 2026")
      expect(release.reload.release_on).to be_nil
    end

    it "refuses what is not a date" do
      choose("2026-02-30")

      expect(notice).to include("Elige una fecha del calendario.")
      expect(release.reload.release_on).to be_nil
    end

    it "is only offered to a release" do
      get page_of(first)

      expect(page.at_css("#release-on-#{first.id}")).to be_nil
    end
  end

  it "is offered as a type when adding a story" do
    get project_path(project, adding: "backlog")

    expect(page.css("form.add select option").map(&:text)).to include("Entrega")
  end

  it "says that it has no date when the owner takes it away, and that it has another when they change it" do
    date(Date.new(2026, 12, 20))
    form = -> { get(page_of(release)) && page.at_css("#release-on-#{release.id}").ancestors("form").first }

    submit(form.call, { _method: "patch", release_on: "2026-12-27" })
    expect(notice).to include("tiene otra fecha de entrega")
    submit(form.call, { _method: "patch", release_on: "" })
    expect(notice).to include("ya no tiene fecha de entrega")
  end
end
