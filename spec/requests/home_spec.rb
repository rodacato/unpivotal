require "rails_helper"

RSpec.describe "My work", type: :request do
  let(:cafe) { create_project(starting_velocity: 8) }
  let(:garden) { create_project(name: "Huerto", space: "Personal", starting_velocity: 5) }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def group(name) = page.at_css("section[aria-label='#{name}']").text.squish

  it "gathers what needs the owner from every project" do
    take(add_story(cafe, "Pagar con tarjeta"), "start", "finish", "deliver")
    take(add_story(garden, "Regar", type: "bug", points: nil), "start")
    %w[Primero Segundo].each { |title| add_story(cafe, title) }
    get root_path

    expect(group("Te toca decidir")).to match(/1.*Pagar con tarjeta Espera < 1 min Cafetería Nube Accept Reject/)
    expect(group("Started y Finished")).to match(/1.*Regar Huerto Finish/)
    expect(group("Sigue")).to include("Primero Cafetería Nube Start")
    expect(group("Sigue")).not_to include("Segundo")
  end

  it "names the type of each row on hover, so a ★ reads as Feature and not as a favourite" do
    story = take(add_story(cafe, "Pagar con tarjeta"), "start")
    get root_path

    expect(row(story).at_css(".row-kind")["title"]).to eq("Feature")
  end

  it "names the project once above the list, not in each row, when every story is of the same one" do
    take(add_story(cafe, "Pagar con tarjeta"), "start")
    add_story(cafe, "Primero")
    get root_path

    expect(page.css(".row-project")).to be_empty
    expect(page.at_css(".panel-head a.panel-fact").text).to eq("Cafetería Nube")
  end

  it "takes a story to Accepted, and back with one undo, without leaving" do
    story = take(add_story(cafe, "Pagar con tarjeta"), "start", "finish", "deliver")
    get root_path(space_id: cafe.space_id)
    press("Accept ##{story.number}")

    expect(request.fullpath).to eq(root_path(space_id: cafe.space_id))
    expect(notice).to include("quedó aceptada.")
    expect(group("Te toca decidir")).to include("Nada espera tu decisión.")
    press("Deshacer")
    expect(group("Te toca decidir")).to include("Pagar con tarjeta")
  end

  it "asks for the reason of a Reject in place, and keeps the space" do
    story = take(add_story(cafe, "Pagar con tarjeta"), "start", "finish", "deliver")
    get root_path(space_id: cafe.space_id)
    get row(story).at_css("a[aria-label='Reject ##{story.number}']")["href"]
    expect(page.at_css("form.reject a")["href"]).to eq(root_path(space_id: cafe.space_id, open: story.id))

    submit(page.at_css("form.reject"), { _method: "patch", reason: "No deja elegir otra tarjeta." })
    expect(request.fullpath).to eq(root_path(space_id: cafe.space_id))
    expect(group("Started y Finished")).to include("Rechazada: No deja elegir otra tarjeta.")
  end

  it "says Delivered in words while the reason of a Reject is written, as its buttons are gone" do
    story = take(add_story(cafe, "Pagar con tarjeta"), "start", "finish", "deliver")
    get root_path(rejecting: story.id)

    expect(row(story).at_css(".row-end").text.squish).to be_empty
    expect(page.at_css("#open-#{story.id} .story-status").text.squish).to eq("Estado Delivered")
  end

  it "sets apart what is blocked, and goes on with the next one that can start" do
    waiting, free = %w[Primero Segundo].map { |title| add_story(cafe, title) }
    get root_path
    expect(page.at_css("section[aria-label='Bloqueadas']")).to be_nil

    run(:Block, waiting.id, reason: "Espera a Infraestructura")
    get root_path
    expect(group("Bloqueadas")).to match(/1 .*Primero Sin Start · Espera a Infraestructura\z/)
    expect(group("Sigue")).to include(free.title)
    expect(group("Sigue")).not_to include(waiting.title)

    run(:Block, free.id, reason: "Espera lo mismo")
    get root_path
    expect(group("Sigue")).to include("Nada listo para empezar.")
  end

  it "starts with how many wait in each group that has any, and each count leads to its group" do
    take(add_story(cafe, "Pagar con tarjeta"), "start", "finish", "deliver")
    waiting = add_story(cafe, "Primero")
    add_story(garden, "Regar")
    jumps = lambda do |path|
      get path
      page.css(".jump a").map { |link| [ link.text.squish, page.at_css(link["href"])["aria-label"] ] }
    end
    expect(jumps.(root_path)).to eq([ [ "Te toca decidir 1", "Te toca decidir" ], [ "Sigue 2", "Sigue" ] ])

    run(:Block, waiting.id, reason: "Espera a Infraestructura")
    expect(jumps.(root_path).map(&:first)).to eq([ "Te toca decidir 1", "Bloqueadas 1", "Sigue 1" ])
    expect(jumps.(root_path(space_id: garden.space_id)).map(&:first)).to eq([ "Sigue 1" ])
  end

  it "says how long each delivered story waits since its last delivery, and keeps them by project" do
    recent = take(add_story(cafe, "Pagar con tarjeta"), "start", "finish", "deliver", now: BoardHelper::THURSDAY - 5.hours)
    old = take(add_story(garden, "Regar"), "start", "finish", "deliver", now: BoardHelper::THURSDAY - 9.days)
    started = take(add_story(cafe, "Repetir el pedido"), "start")
    get root_path

    expect([ recent, old, started ].map { |story| row(story).at_css(".row-waits")&.text&.squish }).to eq([ "Espera 5 h", "Espera 9 d", nil ])
    expect(group("Te toca decidir")).to match(/Pagar con tarjeta.*Regar/)

    run(:Reject, old.id, reason: "Falta la manguera")
    take(old, "finish", "deliver", now: BoardHelper::THURSDAY - 30.minutes)
    get root_path
    expect(row(old).at_css(".row-waits").text.squish).to eq("Espera 30 min")
  end

  it "opens a story of the plan in place with its title, and moves it there, as nothing is dragged in My work" do
    first, second = %w[Primero Segundo].map { |title| add_story(cafe, title) }
    get root_path
    get page.at_css("#story-#{first.id} .row-title")["href"]
    press("Bajar ##{first.number}")

    expect(titles(cafe, "backlog")).to eq(%w[Segundo Primero])
    expect(group("Sigue")).to include(second.title)
  end

  it "shows one space only, also where the owner left off" do
    take(add_story(cafe, "Pagar con tarjeta"), "start", now: BoardHelper::THURSDAY - 1.hour)
    watering = take(add_story(garden, "Regar"), "start")
    run(:WriteNote, watering.id, body: "Falta la manguera.")
    get root_path
    expect(page.at_css(".left-off").text.squish).to eq("Dónde me quedé: Huerto ##{watering.number} · hoy 10:00 · «Falta la manguera.»")

    get root_path(space_id: cafe.space_id)
    expect(page.at_css("main").text).not_to include("Regar", "Huerto")
    expect(page.at_css(".left-off").text.squish).to eq("Dónde me quedé: Cafetería Nube #1 · hoy 09:00 · Pagar con tarjeta")
    expect(page.at_css(".left-off .project-mark")).to be_present
    expect(page.at_css(".sidebar-spaces [aria-current]").text).to eq("Freelance")
  end

  it "says how each project is going, and leaves out the paused ones" do
    add_story(cafe, points: 5, panel: "current")
    garden.pauses.create!(paused_on: Date.current)
    take(add_story(garden, "Podar"), "start")
    add_story(garden, "Regar")
    get root_path

    expect(page.css(".project-band").map { |band| band.text.squish }).to eq([ "Cafetería Nube Freelance 5 por terminar · caben 3 más" ])
    expect(group("Sigue")).not_to include("Regar")
    expect(page.at_css(".left-off")).to be_nil
  end

  it "is where the brand leads from anywhere else, without the chosen space" do
    cafe
    get root_path
    expect(page.at_css(".top-bar .brand").name).to eq("span")

    [ root_path(space_id: cafe.space_id), project_path(cafe), settings_path, new_import_path ].each do |path|
      get path
      expect(page.at_css(".top-bar a.brand")["href"]).to eq(root_path)
    end
  end

  it "is marked on the brand in its views, and not in a project" do
    [ root_path, root_path(space_id: cafe.space_id), summary_path, side_by_side_path ].each do |path|
      get path
      expect(page.at_css(".top-bar .brand")["aria-current"]).to eq("page")
    end
    get project_path(cafe)
    expect(page.at_css(".top-bar .brand")["aria-current"]).to be_nil
  end

  it "keeps the last project in view, so there is always a way back to it" do
    cafe
    get root_path
    expect(page.at_css(".switcher-back")).to be_nil

    get page_of(add_story(garden, "Regar"))
    get root_path
    expect(page.at_css(".switcher-back")["href"]).to eq(project_path(garden))
  end

  it "starts by creating or importing a project" do
    get root_path

    expect(page.css("main a").map { |link| link["href"] }).to eq([ new_project_path, new_import_path ])
    get new_import_path
    expect(page.at_css("main").text).to include("Importar", "GitHub Projects")
  end
end
