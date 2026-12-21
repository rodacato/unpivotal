require "rails_helper"

RSpec.describe "Archiving a project", type: :request do
  let!(:cafe) { create_project(name: "Cafetería Nube", repositories: [ "github.com/nube/cafeteria" ]) }
  let!(:tests) { create_project(name: "Pruebas", repositories: [ "github.com/nube/pruebas" ]) }
  let!(:idea) { take(add_story(tests, "Probar la tarjeta"), "start") }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def archive(project = tests)
    get edit_project_path(project)
    press("Archivar proyecto")
  end

  it "takes it out of the menu, My work, side by side and the search, and says where it comes back from" do
    get project_path(tests)
    archive

    expect(request.path).to eq(root_path)
    expect(notice).to include("Pruebas quedó archivado. Lo restauras en Ajustes de la cuenta.")
    post search_path, params: { text: "tarjeta" }
    [ root_path, side_by_side_path, search_path, search_path(space_id: tests.space_id) ].each do |path|
      get path
      expect(page.css(".top-bar, .sidebar, main").text).not_to include("Pruebas", "Probar la tarjeta")
    end
  end

  it "is no place to send a story, nor one that a token is made for" do
    story = add_story(cafe, "Pagar con tarjeta")
    archive

    get project_path(cafe, open: story.id)
    expect(page.at_css("main").text).not_to include("Pruebas")
    expect(page.css(".strip").text).not_to include("Pruebas")
    get agent_path(create_agent)
    offered = page.css("option").map(&:text)
    expect(offered).to include("Freelance / Cafetería Nube")
    expect(offered).not_to include("Freelance / Pruebas")
    expect(run(:ChangeProject, story.id, project_id: tests.id)).to refused(:project_gone)
  end

  it "keeps everything, says so on its board, and comes back as it was from either settings" do
    before = [ idea.reload.attributes, tests.repositories.map(&:address) ]
    archive
    get project_path(tests)
    expect(page.at_css(".strip").text).to include("Archivado: no sale en tus listas.")
    expect(row(idea)).to be_present

    get settings_path
    expect(page.at_css("main").text.squish).to include("Freelance 1 proyecto ")
    press("Restaurar Pruebas")
    expect(request.path).to eq(project_path(tests))
    expect(page.at_css(".strip").text).not_to include("Archivado", "En pausa")
    expect([ idea.reload.attributes, tests.repositories.reload.map(&:address) ]).to eq(before)
    get settings_path
    expect(page.at_css("#archived-projects")).to be_nil

    archive
    get edit_project_path(tests)
    press("Restaurar proyecto")
    expect(tests.reload).not_to be_archived
  end

  it "does not count its archived weeks in the velocity, and leaves a pause from before as it was" do
    archive
    travel_to BoardHelper::THURSDAY + 5.weeks
    tests.reload.restore
    expect(tests.pauses.map { |pause| [ pause.paused_on, pause.resumed_on ] }).to eq([ [ Date.new(2026, 12, 10), Date.new(2027, 1, 14) ] ])

    cafe.pauses.create!(paused_on: Date.current)
    travel_to BoardHelper::THURSDAY + 6.weeks
    cafe.archive
    cafe.restore
    expect(cafe.reload).to be_paused
  end

  it "counts the week in the velocity when it is back in the same one, as if it had never been away" do
    archive
    travel_to BoardHelper::THURSDAY + 2.days
    tests.reload.restore

    expect(tests.reload.pauses).to be_empty
  end

  it "does not look like a new board when every project is archived, and says where they are" do
    [ tests, cafe ].each(&:archive)
    get root_path

    expect(page.at_css("main").text).not_to include("Crea tu primer proyecto")
    expect(page.at_css("main a[href='#{settings_path(anchor: "archived-projects")}']").text).to eq("Ajustes de la cuenta")
    expect(page.at_css(".switcher")).to be_present
  end

  it "hides a story that moved to it, also from a search of the number it left" do
    moved = add_story(cafe, "Pagar con puntos")
    number = moved.number
    run(:ChangeProject, moved.id, project_id: tests.id).value!
    found = -> { Search.new(number.to_s, within: Story.where(project: Project.active), aliases_in: Project.active).stories.map(&:title) }
    expect(found.call).to include("Pagar con puntos")

    archive
    expect(found.call).not_to include("Pagar con puntos")
  end

  it "ends what it blocked, and what was blocked in it, in the summaries from that day" do
    waiting = add_story(cafe, "Cobrar")
    run(:BlockBy, waiting.id, blocking_id: idea.id)
    run(:Block, add_story(tests, "Devolver").id, reason: "Espera el banco")
    blocked = ->(day) { SummaryPage.new(space: nil, day:, week: nil, today: Date.current).blocked.map { |story, _| story.title } }
    travel_to BoardHelper::THURSDAY + 2.days
    expect(blocked.call("2026-12-12")).to eq(%w[Cobrar Devolver])

    archive
    expect(blocked.call("2026-12-12")).to be_empty
    expect(blocked.call("2026-12-11")).to eq(%w[Cobrar Devolver])
  end

  it "frees a story of another project that waits for one of it, until it is back" do
    waiting = add_story(cafe, "Cobrar")
    run(:BlockBy, waiting.id, blocking_id: idea.id)
    start = -> { get(project_path(cafe)) && row(waiting).at_css("button[aria-label='Start ##{waiting.number}']") }
    expect(start.call).to be_nil

    archive
    expect(start.call).to be_present
    tests.reload.restore
    expect(start.call).to be_nil
  end

  it "stays in the summary of a day that passed and in the export" do
    archive
    get summary_path(day: "2026-12-10")
    expect(page.at_css("main").text).to include("Probar la tarjeta")
    expect(Export.new([ tests.space ], now: Time.current).to_json).to include("Pruebas", "Probar la tarjeta")
  end

  it "is out of reach of every agent, which is told that it is archived and not to create another" do
    archive
    board, limited = token_of(create_agent), token_of(create_agent(handle: "otro", name: "Otro"), project: tests)

    [ [ board, { repository: "git@github.com:nube/pruebas.git" } ], [ board, { project: "Pruebas" } ], [ limited, { project: "Pruebas" } ] ].each do |token, where|
      said = use("context", token:, **where)
      expect(said.keys).to eq(%i[problem you])
      expect(said[:problem]).to start_with("Pruebas is archived")
    end
    expect(use("read_story", token: board, project: "Pruebas", story: idea.number)[:problem]).to start_with("Pruebas is archived")
  end

  it "still asks an agent for the space when an active project has the same name" do
    create_project(name: "Pruebas", space: "Personal")
    archive
    token = token_of(create_agent)

    expect(use("context", token:, project: "Pruebas")[:problem]).to include("Say it as Space/Name")
    expect(use("context", token:, project: "Personal/Pruebas")[:project]).to include(space: "Personal")
  end

  it "says nothing of an archived project to a token that never reached it" do
    archive
    token = token_of(create_agent, project: cafe)

    expect(use("context", token:, project: "Pruebas")).to eq(use("context", token:, project: "Nadie"))
    expect(use("context", token:, repository: "github.com/nube/pruebas").to_s).not_to include("archived")
  end
end
