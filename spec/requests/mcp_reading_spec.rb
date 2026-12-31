require "rails_helper"

RSpec.describe "What an agent reads", type: :request do
  let(:token) { token_of(create_agent(role: "review")) }
  let(:cafe) { create_project(repositories: [ "github.com/nube/cafeteria" ]) }
  let(:tasks) { create_project(name: "Mis pendientes", space: "Empleo") }
  let(:codex) { Actor.agent("codex", name: "Codex", tool: "Codex") }

  def context(**where) = use("context", token:, **where)
  def titles_in(stories) = stories.map { |story| story[:title] }

  it "is the context of the repository where it works, however its address is written" do
    started = add_story(cafe, "Repetir el último pedido")
    run(:Start, started.id, actor: codex)
    5.times { |index| run(:WriteNote, started.id, body: "Nota #{index}", actor: codex, now: BoardHelper::THURSDAY + index.minutes) }
    take(add_story(cafe, "Terminada"), "start", "finish", "deliver", "accept")
    add_story(cafe, "Elegida", panel: "current")
    7.times { |index| add_story(cafe, "Después #{index}") }
    run(:Block, Story.find_by!(title: "Después 0").id, reason: "Espera los precios")
    add_story(cafe, "Idea", panel: "icebox")

    said = context(repository: "git@github.com:Nube/cafeteria.git")
    expect(said[:project]).to eq(name: "Cafetería Nube", space: "Freelance", repositories: [ "github.com/nube/cafeteria" ])
    expect(said[:you]).to eq(agent: "claude", name: "Claude", role: "review", reach: "the whole board")
    expect(titles_in(said[:current])).to eq([ "Repetir el último pedido", "Elegida" ])
    expect(said[:current].first).to include(state: "started", in_progress_by: "codex")
    expect(said[:current].first[:latest_notes].map { |note| note.values_at(:by, :text) }).to eq([ [ "codex", "Nota 4" ], [ "codex", "Nota 3" ], [ "codex", "Nota 2" ] ])
    expect(titles_in(said[:next_in_backlog])).to eq((0..4).map { |index| "Después #{index}" })
    expect(said[:next_in_backlog].first[:waits_for]).to match([ include(reason: "Espera los precios") ])
    expect(said[:more_in_backlog]).to eq(2)
    expect(said[:instructions]).to include("Work on one story at a time")
  end

  it "gives the preferences of the project, and its instructions say to follow them" do
    create_project(name: "Tienda", language: "en")
    said = context(project: "Tienda")

    expect(said[:preferences]).to eq(language: "English")
    expect(said[:instructions]).to include("follow the preferences of the project")
    expect(said[:instructions]).not_to include("language that the board already uses")
  end

  it "asks in the preferences of a confidential project what not to write, and says nothing of it in the others" do
    create_project(name: "Del trabajo", confidential: true)
    cafe

    expect(context(project: "Del trabajo")[:preferences][:confidential]).to include("no data of clients or people", "credentials", "code", "traces", "internal addresses", "words of the owner")
    expect(context(project: "Cafetería Nube")[:preferences]).to eq(language: "Spanish")
  end

  it "is the same project from any of its repositories, and names them all" do
    create_project(name: "Tienda", repositories: %w[github.com/nube/web github.com/nube/api github.com/nube/movil])

    %w[web api movil].each do |name|
      expect(context(repository: "git@github.com:nube/#{name}.git")[:project])
        .to eq(name: "Tienda", space: "Freelance", repositories: %w[github.com/nube/web github.com/nube/api github.com/nube/movil])
    end
  end

  it "brings the lessons of that project" do
    run(:WriteNote, add_story(cafe).id, body: "La pasarela cobra dos veces si se reintenta.", lesson: true)
    run(:WriteNote, add_story(tasks).id, body: "De otro proyecto", lesson: true)

    expect(context(project: "cafetería nube")[:lessons].map { |lesson| lesson[:text] }).to eq([ "La pasarela cobra dos veces si se reintenta." ])
  end

  it "brings every lesson, however many there are" do
    story = add_story(cafe)
    31.times { |number| run(:WriteNote, story.id, body: "Aprendizaje #{number}", lesson: true) }

    expect(context(project: cafe.name)[:lessons].size).to eq(31)
  end

  it "holds nothing of another project" do
    cafe
    run(:WriteNote, take(add_story(tasks, "Documentar las altas"), "start").id, body: "Falta el permiso")
    context(project: "Cafetería Nube")

    expect(response.body).not_to include("Mis pendientes", "Empleo", "Documentar", "permiso")
  end

  it "does not guess a project, and does not name the others" do
    tasks
    expect(context(repository: "https://github.com/nube/otro")[:problem]).to eq("No project has the repository github.com/nube/otro.")
    expect(said_an_error?).to be(true)
    expect(response.body).not_to include("Mis pendientes")
    expect(context[:problem]).to include("Say which project")
    expect(context(project: "Otro")[:problem]).to include("There is no project")
  end

  it "says which agent asks, also when it finds no project" do
    [ {}, { repository: "https://github.com/nube/otro" }, { project: "Otro" } ].each do |where|
      expect(context(**where)[:you]).to eq(agent: "claude", name: "Claude", role: "review", reach: "the whole board")
    end
  end

  it "asks for the space when two projects share the name" do
    cafe
    create_project(name: "Cafetería Nube", space: "Personal")

    expect(context(project: "Cafetería Nube")[:problem]).to include("Space/Name")
    expect(context(project: "Personal/Cafetería Nube")[:project]).to include(space: "Personal")
  end

  it "lists one list of a project in its order, by pages, without the archived ones" do
    stub_const("Agents::ListStories::PAGE", 2)
    3.times { |n| add_story(cafe, "Historia #{n}", panel: "icebox", points: nil) }
    run(:Archive, add_story(cafe, "Archivada", panel: "icebox", points: nil).id)
    accepted = add_story(cafe, "Ya aceptada", panel: "icebox", points: nil, type: "chore")
    %i[Start Finish].each { |step| run(step, accepted.id) }
    add_story(create_project(name: "Otro", space: "Empleo"), "De otro proyecto", panel: "icebox", points: nil)
    expect(accepted.reload.state).to eq("accepted")
    in_order = cafe.stories.kept.where(list: "icebox").where.not(id: accepted.id).in_order.pluck(:number)
    pages = [ 0, 2 ].map { |skip| use("list_stories", token:, repository: "github.com/nube/cafeteria", list: "icebox", skip:) }

    expect(pages.flat_map { |page| page[:stories].map { |card| card[:story] } }).to eq(in_order)
    expect(pages.map { |page| page[:there_are_more] }).to eq([ true, nil ])
    expect(in_order.size).to eq(3)
  end

  it "finds a project with a slash in its name" do
    create_project(name: "CI/CD", space: "Personal")

    [ "CI/CD", "personal/ci/cd" ].each { |name| expect(context(project: name)[:project]).to include(name: "CI/CD") }
  end

  it "finds stories of one project only" do
    add_story(cafe, "Pagar con tarjeta")
    add_story(tasks, "Pagar la tarjeta de accesos")

    expect(titles_in(use("search", token:, text: "TARJETA", project: "Cafetería Nube")[:stories])).to eq([ "Pagar con tarjeta" ])
  end

  it "finds by tasks and labels only inside the reach of its token, as if the rest did not exist" do
    scoped = token_of(create_agent(name: "Otro", role: "review"), project: cafe)
    inside = add_story(cafe, "Pagar con tarjeta")
    run(:AddTasks, inside.id, text: "Probar el reembolso")
    run(:AddLabel, inside.id, text: "pagos")
    outside = add_story(tasks, "Pagar la renta")
    run(:AddTasks, outside.id, text: "Pedir el reembolso")
    run(:AddLabel, outside.id, text: "pagos")

    expect(titles_in(use("search", token: scoped, text: "reembolso", project: cafe.name)[:stories])).to eq([ inside.title ])
    expect(titles_in(use("search", token: scoped, text: "etiqueta:pagos", project: cafe.name)[:stories])).to eq([ inside.title ])
    expect(use("search", token: scoped, text: "etiqueta:pagos", project: tasks.name).to_s).not_to include("Pagar la renta")
    expect(said_an_error?).to be(true)
  end

  it "finds a label only by its whole name, whatever its capitals, also with a token that only reads" do
    labelled = add_story(cafe, "Pagar con tarjeta")
    run(:AddLabel, labelled.id, text: "Necesita Diseño").value!
    reader = token_of(create_agent(handle: "panel", name: "Panel"), can: [])
    found = ->(text) { titles_in(use("search", token: reader, text:, project: cafe.name)[:stories]) }

    expect(found.call('label:"NECESITA diseño"')).to eq([ labelled.title ])
    expect(found.call("label:necesita")).to be_empty
  end

  it "reads the epic of a story, and finds the stories of one with epic:" do
    story = add_story(cafe, "Pagar con tarjeta")
    run(:ChangeEpic, story.id, epic_id: cafe.epics.create!(name: "Pagos", position: 1).id)
    add_story(cafe, "Fuera del epic")

    expect(use("read_story", token:, story: story.number, project: cafe.name)).to include(epic: "Pagos")
    expect(titles_in(use("search", token:, text: "epic:pagos", project: cafe.name)[:stories])).to eq([ story.title ])
  end

  it "lists the epics of a project in their order, with how far along each one is" do
    cafe.epics.create!(name: "Entregas a domicilio", position: 2)
    pagos = cafe.epics.create!(name: "Pagos", description: "Cobrar sin efectivo", position: 1)
    planned = add_story(cafe, "Pagar con tarjeta", points: 3)
    idea = add_story(cafe, "Pagar con puntos", panel: "icebox", points: nil)
    [ planned, idea ].each { |story| run(:ChangeEpic, story.id, epic_id: pagos.id) }

    epics = use("list_epics", token:, project: cafe.name)[:epics]
    expect(epics.map { |epic| epic[:epic] }).to eq([ "Pagos", "Entregas a domicilio" ])
    expect(epics.first).to include(description: "Cobrar sin efectivo", points: { accepted: 0, in_progress: 0, planned: 3 }, ideas_in_icebox: 1)

    run(:ChangeEpic, idea.id, epic_id: cafe.epics.last.id)
    expect(titles_in(use("search", token:, project: cafe.name, text: epics.last[:stories_with])[:stories])).to eq([ "Pagar con puntos" ])
  end

  describe "images" do
    let(:story) { add_story(cafe, "Repetir el último pedido") }

    before do
      run(:AddImage, story.id, filename: "boceto-inicio.png", data: TestImages::PNG)
      run(:AddImage, story.id, filename: "error.jpg", data: TestImages::JPEG)
    end

    it "lists the images of a story by their number, without their bytes" do
      said = use("read_story", token:, project: cafe.name, story: story.number)

      expect(said[:images]).to eq([
        { image: 1, name: "boceto-inicio.png", type: "image/png", kilobytes: 1 },
        { image: 2, name: "error.jpg", type: "image/jpeg", kilobytes: 1 }
      ])
      expect(response.body).not_to include(Base64.strict_encode64(TestImages::PNG))
    end

    it "shows one image to look at, and says which it is" do
      image, about = parts_of("read_image", token:, project: cafe.name, story: story.number, image: 2)

      expect(image).to eq("type" => "image", "data" => Base64.strict_encode64(TestImages::JPEG), "mimeType" => "image/jpeg")
      expect(JSON.parse(about["text"])).to eq("story" => story.number, "image" => 2, "name" => "error.jpg")
    end

    it "shows no image too large for a model to take, and says so instead" do
      run(:AddImage, story.id, filename: "captura-enorme.png", data: TestImages::PNG + ("\0" * Agents::ReadImage::LARGEST))

      expect(use("read_image", token:, project: cafe.name, story: story.number, image: 3)).to eq(problem: "Image 3 is too large for a model to look at. Ask the owner what it shows.")
      expect(response.body.bytesize).to be < 10_000
    end

    it "says when a story has no image of that number" do
      expect(use("read_image", token:, project: cafe.name, story: story.number, image: 3)).to eq(problem: "Story ##{story.number} has no image 3.")
      expect(use("read_image", token:, project: cafe.name, story: story.number, image: 0)[:problem]).to include("no image 0")
    end

    it "reaches no image of a project outside its token, as if it did not exist" do
      scoped = token_of(create_agent(handle: "otro", name: "Otro", role: "review"), project: tasks)

      said = use("read_image", token: scoped, project: cafe.name, story: story.number, image: 1)

      expect(said).to eq(problem: "There is no project with that name.")
      expect(response.body).not_to include(Base64.strict_encode64(TestImages::PNG))
    end

    it "keeps the image's name and bytes out of the logs" do
      log = StringIO.new
      Rails.logger.broadcast_to(logger = ActiveSupport::Logger.new(log, level: :info))
      parts_of("read_image", token:, project: cafe.name, story: story.number, image: 1)
      Rails.logger.stop_broadcasting_to(logger)

      expect(log.string).not_to include("boceto-inicio", Base64.strict_encode64(TestImages::PNG))
    end
  end

  it "never finds a story by a number that it left in another project" do
    scoped = token_of(create_agent(handle: "otro", name: "Otro", role: "review"), project: cafe)
    shop = create_project(name: "Tienda en línea")
    add_story(cafe, "Repetir el pedido")
    moved = add_story(cafe, "Pagar con tarjeta")
    old = moved.number
    run(:ChangeProject, moved.id, project_id: shop.id)

    expect(use("search", token: scoped, text: "##{old}", project: cafe.name)[:stories]).to be_empty
    expect(use("search", token:, text: "##{old}", project: shop.name)[:stories]).to be_empty
  end

  it "reads a story whole, with who wrote each note" do
    story = add_story(cafe, "Pagar con tarjeta", description: "Sin volver a escribirla.")
    run(:WriteNote, story.id, body: "Mía")
    run(:WriteNote, story.id, body: "Del agente", actor: codex, lesson: true, now: BoardHelper::THURSDAY + 1.hour)
    said = use("read_story", token:, project: cafe.name, story: story.number)

    expect(said).to include(title: "Pagar con tarjeta", description: "Sin volver a escribirla.", project: "Cafetería Nube", points: 3, text_version: be_present)
    expect(said[:notes]).to match([ include(by: "codex", text: "Del agente", lesson: true), include(by: "owner", text: "Mía") ])
    expect(use("read_story", token:, project: cafe.name, story: 99_999_999)[:problem]).to include("There is no story #99999999")
  end

  it "refuses what a tool does not take" do
    expect(use("search", token:, text: "x", project: cafe.name, actor: "owner")).to include("actor")
    expect(said_an_error?).to be(true)
  end
end
