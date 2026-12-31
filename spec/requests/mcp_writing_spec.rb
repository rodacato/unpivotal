require "rails_helper"

RSpec.describe "What an agent writes", type: :request do
  let(:claude) { create_agent(role: "implementation") }
  let(:token) { token_of(claude) }
  let!(:cafe) { create_project(repositories: [ "github.com/nube/cafeteria" ]) }

  def write(tool, as: token, model: "modelo-inventado", project: cafe.name, **arguments) = use(tool, token: as, model:, **{ project: }.compact, **arguments)
  def everything = [ Story, Note, Task, Label, StoryLabel, Epic, Blocker, Event ].map { |table| table.order(:id).map(&:attributes) }

  it "takes a story from an idea to Delivered, and every event says who did it" do
    created = write("create_story", project: nil.to_s, repository: "https://github.com/nube/cafeteria", title: "Pagar con tarjeta", type: "feature", list: "icebox")
    number = created[:story]
    write("estimate", story: number, points: 3)
    write("start", story: number)
    write("add_note", story: number, text: "Se probó con una tarjeta vencida.")
    write("finish", story: number)
    expect(write("deliver", stories: [ number ])[:delivered]).to match([ include(state: "delivered", list: "current", points: 3) ])

    events = cafe.stories.find_by!(number:).events
    expect(events.map(&:kind)).to eq(%w[created estimated started note_added finished delivered])
    expect(events.map(&:actor).uniq).to eq([ "agent:claude" ])
    expect(events.map { |event| event.data["author"] }.uniq)
      .to eq([ { "name" => "Claude", "tool" => "Claude Code", "role" => "implementation", "model" => "modelo-inventado" } ])
  end

  it "receives the address of the story it creates, reads or changes, which opens its page" do
    created = write("create_story", title: "Pagar con tarjeta", type: "bug", list: "icebox")
    number = created[:story]
    version = use("read_story", token:, project: cafe.name, story: number)[:text_version]
    answers = [
      created, use("read_story", token:, project: cafe.name, story: number), write("start", story: number),
      write("edit_story", story: number, text_version: version, title: "Pagar con dos tarjetas"), write("start", story: number)[:now]
    ]
    expect(answers.pluck(:url).uniq).to eq([ "http://www.example.com/projects/#{cafe.id}/stories/#{number}" ])

    create_owner
    log_in
    get created[:url]
    expect(response.body).to include("Pagar con dos tarjetas")
  end

  it "is in the summary of that day" do
    story = add_story(cafe, "Repetir el último pedido")
    travel_to(BoardHelper::THURSDAY) do
      write("start", story: story.number)
      write("add_note", story: story.number, text: "Falta un producto agotado.")
      create_owner
      log_in
      get summary_path(day: "2026-12-10")
    end

    expect(page.at_css("main").text.squish).to include("Repetir el último pedido Claude · Implementación Nota de Claude a las 10:00: Falta un producto agotado.")
  end

  it "says why something was refused, and how the story is, and writes nothing" do
    story = add_story(cafe, "Sin puntos", panel: "icebox", points: nil)
    before = everything

    expect(write("start", story: story.number)).to match(refused: "needs_estimate", why: /necesita puntos/, now: include(state: "unstarted", list: "icebox"))
    expect(said_an_error?).to be(true)
    expect(write("create_story", project: cafe.name, title: "Otra", type: "feature", list: "backlog")).to include(refused: "needs_estimate")
    expect(write("deliver", stories: [ story.number ])[:not_delivered]).to match([ include(refused: "wrong_state") ])
    expect(said_an_error?).to be(true)
    expect(everything).to eq(before)
  end

  it "says why in English when the owner chose English for the interface" do
    create_owner.update!(locale: "en")
    story = add_story(cafe, "Sin puntos", panel: "icebox", points: nil)

    expect(write("start", story: story.number)).to include(refused: "needs_estimate", why: /needs points/)
  end

  it "has no way to purge, to export or to say that it is somebody else" do
    delivered = take(add_story(cafe), "start", "finish", "deliver")
    before = everything

    %w[purge export import].each do |tool|
      expect(ask_mcp("tools/call", token:, name: tool, arguments: { story: delivered.number, model: "x" })).to have_key("error")
    end
    [ { actor: "owner" }, { role: "review" }, { author: { name: "Adrian" } } ].each do |claim|
      write("add_note", story: delivered.number, text: "Hola", **claim)
      expect(said_an_error?).to be(true)
    end
    use("add_note", token:, project: cafe.name, story: delivered.number, text: "Sin modelo")
    expect(said_an_error?).to be(true)
    expect(everything).to eq(before)
  end

  it "reads a number only in the project named, and touches nothing of another one, nor what blocks it" do
    pendientes = create_project(name: "Mis pendientes", space: "Empleo")
    2.times { add_story(pendientes, "Antes") }
    other = add_story(pendientes, "Documentar las altas")
    blocker = run(:Block, other.id, reason: "Espera accesos").value!.data["blocker_id"]
    mine = add_story(cafe)
    version = Agents::Card.text_version(other)
    before = everything

    { "read_story" => {}, "read_image" => { image: 1 }, "start" => {}, "finish" => {}, **%w[archive restore].to_h { |tool| [ tool, { order: "x" } ] },
      "undo" => { change: other.events.last.id, order: "x" },
      "reject" => { reason: "x", order: "x" }, "move" => { list: "icebox", order: "x" }, "estimate" => { points: 3 }, "block" => { reason: "x" }, "unblock" => { blocker: },
      "add_note" => { text: "x", lesson: true }, "edit_story" => { text_version: version, title: "x" } }.each do |tool, rest|
      rest = rest.merge(model: "x") unless tool.start_with?("read_")
      said = use(tool, token:, project: cafe.name, story: other.number, **rest)
      expect(said).to eq(problem: "There is no story #3 in Cafetería Nube.")
      expect(use(tool, token:, story: other.number, **rest)[:problem]).to include("Say which project")
    end
    expect(write("unblock", story: mine.number, blocker:)[:problem]).to include("has no blocker")
    expect(write("deliver", stories: [ other.number ])).to eq(problem: "There is no story #3 in Cafetería Nube.")
    expect(everything).to eq(before)
  end

  it "does not change the points that a story already has" do
    story = add_story(cafe, points: 3)

    expect(write("estimate", story: story.number, points: 8)).to include(refused: "only_the_owner_changes_points", now: include(points: 3))
  end

  it "leaves a chore that it finishes in Delivered, for the owner to accept" do
    chore = take(add_story(cafe, "Actualizar la pasarela", type: "chore", points: nil), "start")

    expect(write("finish", story: chore.number)).to include(state: "delivered")
  end

  it "is told why it cannot finish a story with open tasks, and finishes it once they are done" do
    story = take(add_story(cafe, "Repetir el último pedido"), "start")
    write("add_tasks", story: story.number, text: "Copiar el pedido al carrito")

    expect(write("finish", story: story.number)).to match(refused: "tasks_open", why: /Solo el owner hace Finish así/, now: include(state: "started"))
    write("check_task", story: story.number, task: story.tasks.first.id, done: true)
    expect(write("finish", story: story.number)).to include(state: "finished")
  end

  describe "delivering what a deploy shipped" do
    let(:card) { take(add_story(cafe, "Pagar con tarjeta"), "start", "finish") }
    let(:receipt) { take(add_story(cafe, "Enviar el recibo"), "start", "finish") }

    it "delivers several stories in one call, each with its own event, and one named twice only once" do
      said = write("deliver", stories: [ card.number, receipt.number, card.number ])
      expect(said).to match(delivered: [ include(story: card.number, state: "delivered"), include(story: receipt.number, state: "delivered") ])
      expect(Event.where(kind: "delivered").order(:id).pluck(:story_id, :actor)).to eq([ [ card.id, "agent:claude" ], [ receipt.id, "agent:claude" ] ])
    end

    it "delivers the others when one cannot be, and says which one and why" do
      planned = add_story(cafe, "Repetir el último pedido")
      said = write("deliver", stories: [ planned.number, card.number ])
      expect(said_an_error?).to be(false)
      expect(said[:delivered].pluck(:story)).to eq([ card.number ])
      expect(said[:not_delivered]).to match([ include(refused: "wrong_state", now: include(story: planned.number, state: "unstarted")) ])
    end

    it "delivers none when the project does not have one of the numbers" do
      expect(write("deliver", stories: [ card.number, 99 ])).to eq(problem: "There is no story #99 in Cafetería Nube.")
      expect(card.reload.state).to eq("finished")
    end
  end

  it "does not invent a model that the agent cannot tell" do
    write("add_note", story: add_story(cafe).number, text: "Hola", model: "Unknown")

    expect(Event.last.data["author"]).not_to have_key("model")
  end

  describe "a text" do
    let(:story) { add_story(cafe, "Pagar con tarjeta", description: "Uno") }

    def version = use("read_story", token:, project: cafe.name, story: story.number)[:text_version]

    it "is replaced when nobody changed it since it was read" do
      read = version
      edited = write("edit_story", story: story.number, text_version: read, title: "Pagar con tarjeta guardada", description: "Dos")

      expect(story.reload).to have_attributes(title: "Pagar con tarjeta guardada", description: "Dos")
      expect(edited[:text_version]).to eq(version)
      run(:EditText, story.id, field: "description", text: "Del dueño", was: "Dos")
      expect(write("edit_story", story: story.number, text_version: edited[:text_version], description: "Tres")).to include(refused: "changed_elsewhere")
      expect(story.reload.description).to eq("Del dueño")
    end

    it "is refused when too long, says the limit, and writes nothing" do
      read = version
      before = everything
      [
        [ "add_note", { story: story.number, text: "a" * 200_000 }, "20,000" ],
        [ "edit_story", { story: story.number, text_version: read, title: "Pagar", description: "a" * 20_001 }, "20,000" ],
        [ "create_story", { title: "a" * 251, type: "bug", list: "icebox" }, "250" ],
        [ "create_story", { title: "Pagar", type: "bug", list: "icebox", description: "a" * 20_001 }, "20,000" ]
      ].each do |tool, arguments, limit|
        expect(write(tool, **arguments)).to include(why: a_string_including(limit)), tool
      end
      expect(everything).to eq(before)
    end

    it "keeps one edit for each author, also within half an hour" do
      codex = token_of(create_agent(handle: "codex", name: "Codex", tool: "Codex"))
      edit = ->(text, **by) { write("edit_story", story: story.number, text_version: version, description: text, **by) }
      travel_to BoardHelper::THURSDAY
      edit.("Claude")
      edit.("Codex", as: codex)
      edit.("Claude otra vez")
      edit.("Claude sigue")
      edit.("Claude con otro modelo", model: "otro-modelo")

      told = story.events.where(kind: "edited").map { |event| [ event.actor, event.data.dig("author", "model") ] }
      expect(told).to eq([ [ "agent:claude", "modelo-inventado" ], [ "agent:codex", "modelo-inventado" ],
                           [ "agent:claude", "modelo-inventado" ], [ "agent:claude", "otro-modelo" ] ])
    end
  end

  it "saves both texts of a story, or none" do
    story = add_story(cafe, "Pagar con tarjeta", description: "Uno")
    version = Agents::Card.text_version(story)
    before = everything
    edit = Stories::UseCases::EditText.instance_method(:call)
    allow_any_instance_of(Stories::UseCases::EditText).to receive(:call) do |use_case, id, **change|
      change[:was] = "Lo que había antes" if change[:field] == "description"
      edit.bind_call(use_case, id, **change)
    end

    said = write("edit_story", story: story.number, text_version: version, title: "Otro", description: "Dos")
    expect(said).to include(refused: "changed_elsewhere", now: include(title: "Pagar con tarjeta"))
    expect(everything).to eq(before)
  end

  it "blocks a story and lets it go" do
    story = add_story(cafe)
    blocker = write("block", story: story.number, reason: "Espera los precios")[:waits_for].first[:blocker]

    expect(write("start", story: story.number)).to include(refused: "blocked")
    expect(write("unblock", story: story.number, blocker:)).not_to have_key(:waits_for)
    expect(write("unblock", story: story.number, blocker:)).to include(refused: "already_so")
  end

  describe "blocked_by" do
    let(:story) { add_story(cafe, "Pagar con tarjeta guardada") }
    let(:blocking) { add_story(cafe, "Guardar la tarjeta") }

    it "blocks a story by another, and says which one it waits for" do
      said = write("block", story: story.number, blocked_by: blocking.number)

      expect(said[:waits_for]).to match([ { blocker: kind_of(Integer), story: blocking.number } ])
      expect(write("start", story: story.number)).to include(refused: "blocked")
    end

    it "names the project of a story of another project of the space" do
      shop = create_project(name: "Tienda en línea")
      other = add_story(shop, "Abrir la caja")

      expect(write("block", story: story.number, blocked_by: other.number, blocked_by_project: "Tienda en línea")[:waits_for])
        .to match([ { blocker: kind_of(Integer), story: other.number, project: "Tienda en línea" } ])
    end

    it "refuses a cycle, a story of another space, and a reason given with a story" do
      write("block", story: story.number, blocked_by: blocking.number)
      far = add_story(create_project(name: "Casa", space: "Personal"), "Pintar")

      expect(write("block", story: blocking.number, blocked_by: story.number)).to include(refused: "cycle", why: start_with("Cafetería Nube ##{story.number} ya espera"))
      expect(write("block", story: story.number, blocked_by: far.number, blocked_by_project: "Casa")).to eq(problem: "A story can only wait for another of its own space.")
      expect(write("block", story: story.number, blocked_by: blocking.number, reason: "x")).to eq(problem: "Give either reason or blocked_by.")
      expect(write("block", story: story.number, reason: "Tienda ##{blocking.number}")[:problem]).to start_with("That reason names a story.")
    end
  end

  describe "what the owner decides" do
    let(:delivered) { take(add_story(cafe, "Pagar con tarjeta"), "start", "finish", "deliver") }

    def last_change(story) = use("read_story", token:, project: cafe.name, story: story.number).dig(:last_change, :change)

    it "undoes the change that the owner meant, and not one that came later" do
      story = add_story(cafe)
      run(:Estimate, story.id, points: 8)
      meant = last_change(story)
      run(:Start, story.id)

      expect(write("undo", story: story.number, change: meant, order: "regresa los puntos")).to include(refused: "nothing_to_undo", now: include(state: "started", points: 8))
      expect(write("undo", story: story.number, change: delivered.events.last.id, order: "x")[:problem]).to include("has no change")
    end

    it "leaves the owner to take a story back to the project it left, even with their words" do
      shop = create_project(name: "Tienda en línea")
      story = add_story(shop)
      run(:ChangeProject, story.id, project_id: cafe.id)
      before = everything

      answer = write("undo", story: story.reload.number, change: last_change(story), order: "regrésala a la tienda")
      expect(answer[:problem]).to include("Only the owner takes a story back")
      expect(everything).to eq(before)
    end

    it "is refused without their words, and writes nothing" do
      delivered
      before = everything

      { "reject" => { reason: "Falta" }, "undo" => { change: delivered.events.last.id }, "archive" => {}, "restore" => {}, "move" => { list: "icebox" } }.each do |tool, rest|
        [ {}, { order: "" }, { order: " \n" } ].each do |order|
          write(tool, story: delivered.number, **rest, **order)
          expect(said_an_error?).to be(true), "#{tool} was done with #{order}"
        end
      end
      expect(everything).to eq(before)
    end

    it "has no tool to accept, not even with their words" do
      delivered
      before = everything

      answer = ask_mcp("tools/call", token:, name: "accept", arguments: { project: cafe.name, story: delivered.number, model: "x", order: "acepta la de pagos" })
      expect(answer).to have_key("error")
      expect(everything).to eq(before)
    end

    it "is done with them, and the history shows them to the owner" do
      run(:Accept, delivered.id, now: Time.current).value!
      expect(write("undo", story: delivered.number, change: last_change(delivered), order: "no, regrésala")).to include(state: "delivered")
      expect(write("reject", story: delivered.number, reason: "Falta el recibo", order: "recházala, falta el recibo")).to include(state: "started", rejected_because: "Falta el recibo")
      create_owner
      log_in
      get page_of(delivered)

      expect(page.css(".history li").first.text.squish).to end_with("Por tu orden, según el agente: «recházala, falta el recibo»")
    end

    it "includes the order of the plan, the archive and the points of a story that has them" do
      first, second, third = %w[Uno Dos Tres].map { |title| add_story(cafe, title) }
      order = { order: "pon Tres después de Uno" }
      write("move", story: third.number, list: "backlog", after: first.number, **order)
      expect(titles(cafe, "backlog")).to eq(%w[Uno Tres Dos])
      write("move", story: second.number, list: "backlog", place: "top", **order)
      expect(titles(cafe, "backlog")).to eq(%w[Dos Uno Tres])

      expect(write("archive", story: first.number, **order)).to include(archived: true)
      expect(write("restore", story: first.number, **order)).not_to have_key(:archived)
      expect(write("estimate", story: first.number, points: 8, **order)).to include(points: 8)
      expect(write("move", story: first.number, list: "backlog", after: 99, **order)).to eq(problem: "There is no story #99 in Cafetería Nube.")
    end
  end

  it "creates a project in a space that exists, and no space" do
    said = write("create_project", project: nil, order: "crea el proyecto", name: "Huerto", space: "freelance", repository: "git@github.com:nube/huerto.git")
    expect(said).to eq(project: "Huerto", space: "Freelance", repositories: [ "github.com/nube/huerto" ])
    expect(Project.last).to have_attributes(starting_velocity: 5, began_on: Date.current)

    expect(write("create_project", project: nil, order: "crea el proyecto", name: "Otro", space: "Secreto")[:problem]).to include("There is no space")
    expect(write("create_project", project: nil, order: "crea el proyecto", name: "Huerto", space: "Freelance")[:problem]).to include("El nombre ya existe.")
    expect([ Space.count, Project.count ]).to eq([ 1, 2 ])
  end

  it "offers the owner what to do with a repository that no project has, without naming other projects" do
    create_project(name: "Proyecto secreto", space: "Empleo")
    said = write("create_story", project: nil, repository: "git@github.com:nube/huerto.git", title: "x", type: "chore", list: "icebox")

    expect(said).to include(problem: "No project has the repository github.com/nube/huerto.", offer_the_owner: include(/link_repository/, /create_project/, %r{/imports/new}, /Icebox/, /without the board/))
    expect(said.to_s).not_to include("secreto")
    expect(Story.count).to eq(0)
  end

  it "writes the repository of a project only when the owner asked, and then finds the project by it" do
    create_project(name: "Huerto", space: "Personal")
    [ {}, { order: " \n" } ].each do |order|
      write("link_repository", project: "Huerto", repository: "git@github.com:nube/huerto.git", **order)
      expect(said_an_error?).to be(true)
    end
    expect(Project.find_by(name: "Huerto").repositories).to be_empty

    said = write("link_repository", project: "huerto", repository: "git@github.com:nube/huerto.git", order: "es el proyecto Huerto")
    expect(said).to eq(project: "Huerto", space: "Personal", repositories: [ "github.com/nube/huerto" ])
    expect(use("context", token:, repository: "https://github.com/nube/huerto")[:project]).to include(name: "Huerto")
  end

  it "adds one more repository to a project that has one, once, and takes none away" do
    2.times do
      said = write("link_repository", project: cafe.name, repository: "git@github.com:nube/cafeteria-api.git", order: "es de Cafetería Nube")
      expect(said[:repositories]).to eq(%w[github.com/nube/cafeteria github.com/nube/cafeteria-api])
    end
    expect(use("context", token:, repository: "https://github.com/nube/cafeteria-api")[:project]).to include(name: cafe.name)
  end

  it "does not give one repository to two projects" do
    create_project(name: "Huerto", space: "Personal")

    expect(write("link_repository", project: "Huerto", repository: "https://github.com/nube/cafeteria", order: "x")[:problem])
      .to eq("El repositorio github.com/nube/cafeteria ya es de otro proyecto.")
    expect(write("create_project", project: nil, name: "Otro", space: "Personal", repository: "https://github.com/nube/cafeteria", order: "x")[:problem])
      .to eq("El repositorio github.com/nube/cafeteria ya es de otro proyecto.")
    expect(ProjectRepository.pluck(:address)).to eq([ "github.com/nube/cafeteria" ])
    expect(Project.exists?(name: "Otro")).to be(false)
  end

  it "finds a project by a repository whose address has an escaped space" do
    remote = "https://dev.azure.com/nube/Mi%20Tienda/_git/web"
    write("link_repository", repository: remote, order: "liga ese repo")

    expect(use("context", token:, repository: remote).dig(:project, :name)).to eq(cafe.name)
    expect(use("context", token:, repository: "https://dev.azure.com/nube/Mi%Tienda/web")[:problem]).to include("not the address")
  end

  it "does not take what is not an address, to read or to link, and offers no project with it" do
    create_project(name: "Proyecto secreto", space: "Empleo")

    [ "/", "https://", ".git", "git@", ".git.git", "no es una url", "github.com/nube", "cafeteria" ].each do |nothing|
      expect(use("context", token:, repository: nothing).except(:you)).to eq(problem: "That is not the address of a repository. Give the URL of the git remote.")
      expect(write("link_repository", project: "Proyecto secreto", repository: nothing, order: "x")[:problem]).to start_with("That is not the address")
    end
    expect(Project.find_by(name: "Proyecto secreto").repositories).to be_empty
  end

  it "is refused a lesson that carries the report of the work, and writes the same text as a plain note" do
    story = add_story(cafe).number
    longest = "a" * 400
    expect(write("add_note", story:, text: "#{longest}b", lesson: true)[:problem]).to include("up to 400 characters", "401")
    expect(Note.count).to eq(0)

    write("add_note", story:, text: "#{longest}b")
    write("add_note", story:, text: longest, lesson: true)
    expect(Note.order(:id).pluck(:lesson)).to eq([ false, true ])
  end

  it "leaves a lesson for whoever comes next" do
    write("add_note", story: add_story(cafe).number, text: "La pasarela cobra dos veces si se reintenta.", lesson: true)

    expect(use("context", token:, project: cafe.name)[:lessons].first[:text]).to include("cobra dos veces")
  end

  describe "labels" do
    let!(:story) { add_story(cafe, "Pagar con tarjeta guardada") }

    it "labels a story and takes a label away, as the screen does, and reads its labels" do
      expect(write("label_story", story: story.number, label: "Necesita Diseño")).to include(labels: [ "necesita diseño" ])
      write("label_story", story: story.number, label: "pagos")
      expect(use("read_story", token:, project: cafe.name, story: story.number)[:labels]).to eq([ "necesita diseño", "pagos" ])

      expect(write("label_story", story: story.number, label: "pagos", remove: true)).to include(labels: [ "necesita diseño" ])
      expect(story.events.last).to have_attributes(kind: "label_removed", actor: "agent:claude")
    end

    it "is refused a label that cannot be written, and writes nothing" do
      before = everything

      expect(write("label_story", story: story.number, label: "a" * 41)).to include(refused: "label_too_long")
      expect(write("label_story", story: story.number, label: "etiqueta:pagos")).to include(refused: "label_unwritable")
      expect(everything).to eq(before)
    end
  end

  describe "epics" do
    let!(:story) { add_story(cafe, "Pagar con tarjeta guardada") }
    let!(:pagos) { cafe.epics.create!(name: "Pagos", position: 1) }

    it "puts a story in an epic that exists, and takes it out, as the agent that it is" do
      expect(write("put_in_epic", story: story.number, epic: " pagos ")).to include(epic: "Pagos")
      expect(story.events.last).to have_attributes(kind: "epic_changed", actor: "agent:claude")

      expect(write("put_in_epic", story: story.number, epic: "Pagos", remove: true)).not_to have_key(:epic)
      expect(story.reload.epic).to be_nil
    end

    it "gives back the epic that the story had when the owner asks to undo it" do
      run(:ChangeEpic, story.id, epic_id: pagos.id)
      cafe.epics.create!(name: "Catálogo", position: 2)
      write("put_in_epic", story: story.number, epic: "Catálogo")

      expect(write("undo", story: story.number, change: story.events.last.id, order: "regrésala a Pagos")).to include(epic: "Pagos")
    end

    it "writes nothing with an epic of another project, one that does not exist, or one where the story is not" do
      create_project(name: "Tienda en línea").epics.create!(name: "Catálogo", position: 1)
      cafe.epics.create!(name: "Menú", position: 2)
      run(:ChangeEpic, story.id, epic_id: pagos.id)
      before = everything

      expect(write("put_in_epic", story: story.number, epic: "Catálogo")[:problem]).to include("Cafetería Nube has no epic with that name")
      expect(write("put_in_epic", story: story.number, epic: "Inventado")[:problem]).to include("has no epic with that name")
      expect(write("put_in_epic", story: story.number, epic: "Menú", remove: true)).to include(refused: "not_in_that_epic", now: include(epic: "Pagos"))
      expect(everything).to eq(before)
    end

    it "leaves the owner the way back from an Accept" do
      take(story, "start", "finish", "deliver", "accept")
      before = everything

      expect(write("put_in_epic", story: story.number, epic: "Pagos")).to include(refused: "only_the_owner_regroups")
      expect(everything).to eq(before)
      expect(write("put_in_epic", story: story.number, epic: "Pagos", order: "métela en Pagos")).to include(epic: "Pagos", state: "accepted")
      expect(story.events.last.data.dig("author", "order")).to eq("métela en Pagos")
    end

    it "creates an epic after the others only with the words of the owner" do
      [ {}, { order: " \n" } ].each do |order|
        write("create_epic", name: "Entregas", **order)
        expect(said_an_error?).to be(true)
      end
      expect(cafe.epics.pluck(:name)).to eq([ "Pagos" ])

      said = write("create_epic", name: "Entregas", description: "Que llegue a casa", order: "crea el epic Entregas")
      expect(said).to eq(epic: "Entregas", description: "Que llegue a casa", project: "Cafetería Nube")
      expect(cafe.epics.reload.map(&:name)).to eq(%w[Pagos Entregas])
    end

    it "says why an epic was refused, and writes nothing" do
      before = everything

      expect(write("create_epic", name: "PAGOS", order: "créalo")[:problem]).to include("ya existe")
      expect(write("create_epic", name: 'El "nuevo"', order: "créalo")[:problem]).to be_present
      expect(everything).to eq(before)
    end
  end

  describe "tasks" do
    let(:story) { add_story(cafe, "Repetir el último pedido") }

    def read = use("read_story", token:, project: cafe.name, story: story.number)

    it "adds one task per line, and reads them in order with their id" do
      write("add_tasks", story: story.number, text: "- Mostrar el último pedido\n- [x] Copiar el pedido al carrito")
      first, second = story.tasks.ids

      expect(read[:tasks]).to eq([ { task: first, text: "Mostrar el último pedido", done: false }, { task: second, text: "Copiar el pedido al carrito", done: true } ])
      expect(story.events.last).to have_attributes(kind: "tasks_added", actor: "agent:claude")
    end

    it "checks the task that read_story named, also after one before it was removed, and opens it again" do
      run(:AddTasks, story.id, text: "Uno\nDos\nTres")
      named = read[:tasks].find { |task| task[:text] == "Tres" }[:task]
      run(:RemoveTask, story.tasks.first.id)

      write("check_task", story: story.number, task: named, done: true)
      expect(read[:tasks].map { |task| [ task[:text], task[:done] ] }).to eq([ [ "Dos", false ], [ "Tres", true ] ])

      write("check_task", story: story.number, task: named, done: false)
      expect(story.events.last(2).map(&:kind)).to eq(%w[task_done task_reopened])
    end

    it "says why a list was refused, and that a task of another story is not in this one, and writes nothing" do
      run(:AddTasks, story.id, text: "Uno")
      other = add_story(cafe, "Otra").tap { |with_tasks| run(:AddTasks, with_tasks.id, text: "Ajena") }
      before = everything

      expect(write("add_tasks", story: story.number, text: "a" * 251)).to include(refused: "task_too_long")
      expect(write("check_task", story: story.number, task: other.tasks.first.id, done: true)).to eq(problem: "Story ##{story.number} has no task #{other.tasks.first.id}.")
      expect(everything).to eq(before)
    end
  end
end
