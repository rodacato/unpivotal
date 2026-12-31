require "rails_helper"

RSpec.describe "N7: a token reaches only its scope", type: :request do
  let(:claude) { create_agent }
  let!(:cafe) { create_project(repositories: [ "github.com/nube/cafeteria" ]) }
  let!(:pendientes) { create_project(name: "Mis pendientes", space: "Empleo", repositories: %w[github.com/empleo/pendientes github.com/empleo/pendientes-api]) }
  let!(:outside) { add_story(pendientes, "Documentar las altas") }
  let!(:blocker) { run(:Block, outside.id, reason: "Espera accesos").value!.data["blocker_id"] }
  let!(:task) { run(:AddTasks, outside.id, text: "Pedir los accesos").value!.data["task_ids"].first }
  let!(:epic) { pendientes.epics.create!(name: "Accesos", position: 1) }
  let!(:image) { run(:AddImage, outside.id, filename: "accesos-Empleo.png", data: TestImages::PNG) }

  def everything = [ Space, Project, ProjectRepository, Story, Note, Task, Image, Label, StoryLabel, Epic, Blocker, Event ].map { |table| table.order(:id).map(&:attributes) }
  # What a token that only reads has can differ from what one that works has, so both are asked.
  def tools
    lister = create_agent(handle: "lista", name: "Lista")
    [ token_of(lister), token_of(lister, computer: "Lector", can: []) ].flat_map do |token|
      ask_mcp("tools/list", token:)["result"]["tools"].map { |tool| tool["name"] }
    end.uniq
  end

  # A way to reach the project outside with each tool. A new tool without one makes the first example fail.
  def attempts
    on_story = { project: pendientes.name, story: outside.number }
    with_words = { order: "hazlo" }
    {
      "context" => { repository: "git@github.com:empleo/pendientes.git" },
      "search" => { project: pendientes.name, text: "altas" },
      "list_stories" => { project: pendientes.name, list: "backlog" },
      "read_story" => on_story,
      "read_image" => { **on_story, image: 1 },
      "create_story" => { project: pendientes.name, title: "Otra", type: "chore", list: "icebox" },
      "edit_story" => { **on_story, text_version: Agents::Card.text_version(outside), title: "Otra" },
      "estimate" => { **on_story, points: 5 },
      "add_note" => { **on_story, text: "Una nota" },
      "add_tasks" => { **on_story, text: "Una tarea" },
      "check_task" => { **on_story, task:, done: true },
      "label_story" => { **on_story, label: "pagos" },
      "list_epics" => { project: pendientes.name },
      "put_in_epic" => { **on_story, epic: "Accesos" },
      "create_epic" => { project: pendientes.name, name: "Altas", **with_words },
      "block" => { **on_story, reason: "Otra cosa" },
      "unblock" => { **on_story, blocker: },
      "start" => on_story, "finish" => on_story, "deliver" => { project: pendientes.name, stories: [ on_story[:story] ] },
      "link_pull_request" => { **on_story, url: "https://github.com/empleo/pendientes/pull/1" },
      "accept" => { **on_story, **with_words }, "reject" => { **on_story, reason: "No", **with_words },
      "undo" => { **on_story, change: outside.events.last.id, **with_words },
      "move" => { **on_story, list: "icebox", **with_words },
      "archive" => { **on_story, **with_words }, "restore" => { **on_story, **with_words },
      "create_project" => { name: "Otro", space: "Empleo", **with_words },
      "link_repository" => { project: pendientes.name, repository: "github.com/empleo/otro", **with_words }
    }
  end

  it "has a way to reach outside for every tool" do
    # my_work takes no project, and only a token that reads has project_numbers, so each has an example of its own.
    expect([ *attempts.keys, "my_work", "project_numbers" ]).to match_array(tools)
  end

  [ [ "one project", -> { { project: cafe } } ], [ "one space", -> { { space: cafe.space } } ] ].each do |reach, scope|
    it "answers with a token of #{reach} as if what is outside did not exist, and writes nothing" do
      token = token_of(claude, **instance_exec(&scope))
      before = everything

      attempts.each do |tool, arguments|
        said = use(tool, token:, model: "modelo-inventado", **arguments)
        expect(said_an_error?).to be(true), "#{tool} reached outside: #{said}"
        expect(said.to_s).not_to include("Mis pendientes", "Documentar", "Empleo"), "#{tool} told what is outside: #{said}"
      end
      expect(everything).to eq(before)
    end
  end

  it "leaves out of my_work every story outside the token" do
    # What is outside is blocked, so a token of the whole board does get it.
    expect(use("my_work", token: token_of(claude, can: []))[:stories].map { |story| story[:title] }).to include(outside.title)
    inside = take(add_story(cafe, "Pagar con tarjeta"), "start")

    { "Proyecto" => { project: cafe }, "Espacio" => { space: cafe.space } }.each do |computer, scope|
      said = use("my_work", token: token_of(claude, computer:, can: [], **scope))
      expect(said[:stories].map { |story| story[:title] }).to eq([ inside.title ])
      expect(said.to_s).not_to include("Mis pendientes", "Documentar", "Empleo")
    end
  end

  it "answers as missing a blocked_by story outside the token, also in the same space, and writes nothing" do
    inside = add_story(cafe, "Pagar con tarjeta")
    beside = create_project(name: "Tienda en línea")
    beside_story = add_story(beside, "Abrir la caja")
    token = token_of(claude, project: cafe)
    before = everything

    [ [ pendientes, outside ], [ beside, beside_story ] ].each do |project, story|
      said = use("block", token:, model: "x", project: cafe.name, story: inside.number, blocked_by: story.number, blocked_by_project: project.name)
      expect(said).to eq(problem: "There is no project with that name.")
    end
    expect(everything).to eq(before)
  end

  it "answers a task of a story outside the token, named from a story inside, as one that the story does not have" do
    inside = add_story(cafe, "Pagar con tarjeta")
    before = everything

    said = use("check_task", token: token_of(claude, project: cafe), model: "x", project: cafe.name, story: inside.number, task:, done: true)
    expect(said).to eq(problem: "Story ##{inside.number} has no task #{task}.")
    expect(everything).to eq(before)
  end

  it "names no project outside the token in what a blocked_by story waits for" do
    inside = add_story(cafe, "Pagar con tarjeta")
    beside = add_story(create_project(name: "Tienda en línea"), "Abrir la caja")
    run(:BlockBy, inside.id, blocking_id: beside.id)

    said = use("read_story", token: token_of(claude, project: cafe), project: cafe.name, story: inside.number)
    expect(said[:waits_for]).to match([ { blocker: kind_of(Integer), reason: "Otra historia" } ])
    expect(said.to_s).not_to include("Tienda")
    of_the_space = token_of(create_agent(handle: "espacio", name: "Espacio"), space: cafe.space)
    expect(use("read_story", token: of_the_space, project: cafe.name, story: inside.number)[:waits_for])
      .to match([ { blocker: kind_of(Integer), story: beside.number, project: "Tienda en línea" } ])
  end

  it "leaves out of what a story blocks the stories outside the token" do
    blocking = add_story(cafe, "Guardar la tarjeta")
    inside = add_story(cafe, "Pagar con tarjeta")
    beside = add_story(create_project(name: "Tienda en línea"), "Abrir la caja")
    [ inside, beside ].each { |waiting| run(:BlockBy, waiting.id, blocking_id: blocking.id) }

    said = use("read_story", token: token_of(claude, project: cafe), project: cafe.name, story: blocking.number)
    expect(said[:blocks]).to eq([ { story: inside.number } ])
    expect(said.to_s).not_to include("Tienda")
  end

  it "still reaches what is inside, and says what it reaches" do
    token = token_of(claude, project: cafe)

    expect(use("context", token:, repository: "https://github.com/nube/cafeteria")).to include(
      project: include(name: "Cafetería Nube"), you: include(reach: "only the project Cafetería Nube")
    )
    expect(use("context", token: token_of(claude, computer: "Mac"), project: pendientes.name)[:you]).to include(reach: "the whole board")
  end

  it "creates a project only in the space of a token of a space" do
    token = token_of(claude, space: cafe.space)

    expect(use("create_project", token:, model: "x", order: "crea Huerto", name: "Huerto", space: "Freelance")).to include(project: "Huerto")
    expect(Project.find_by(name: "Huerto").space).to eq(cafe.space)
  end

  it "answers the same for any repository of a project outside as for one that nobody has" do
    token = token_of(claude, space: cafe.space)

    said = %w[pendientes pendientes-api nadie].map { |name| use("context", token:, repository: "github.com/empleo/#{name}").to_s.sub("empleo/#{name}", "X") }
    expect(said.uniq.size).to eq(1)
  end

  it "writes no repository with a token that is not of the whole board, so it cannot tell whether one is taken outside" do
    token = token_of(claude, space: cafe.space)
    before = everything

    [ "github.com/empleo/pendientes-api", "github.com/nube/libre" ].each do |repository|
      created = use("create_project", token:, model: "x", order: "x", name: "Otro", space: "Freelance", repository:)
      linked = use("link_repository", token:, model: "x", order: "x", project: "Freelance/Cafetería Nube", repository:)
      expect([ created, linked ].map { |said| said[:problem] }).to all(start_with("Only a token of the whole board"))
    end
    expect(everything).to eq(before)
  end

  it "goes with the place that it names, so a purge never leaves it open to everything" do
    scoped = AgentToken.issue(claude, computer: "Contenedor", project: pendientes)
    spaced = AgentToken.issue(claude, computer: "Otro", space: pendientes.space)
    whole = AgentToken.issue(claude, computer: "Mac")

    Stories::Adapters::Purge.new(pendientes.space).call

    expect(AgentToken.where(id: [ scoped, spaced, whole ].map(&:id))).to eq([ whole ])
    expect { AgentToken.issue(claude, computer: "Ambos", space: cafe.space, project: cafe) }.to raise_error(ActiveRecord::StatementInvalid)
  end
end
