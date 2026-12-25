require "rails_helper"

RSpec.describe "An agent whose token only leaves notes", type: :request do
  let(:reviewer) { create_agent(handle: "claude-qa", name: "Claude QA", role: "review") }
  let(:token) { token_of(reviewer, can: %w[notes]) }
  let!(:cafe) { create_project(repositories: [ "github.com/nube/cafeteria" ]) }
  let!(:delivered) { take(add_story(cafe, "Pagar con tarjeta"), "start", "finish", "deliver") }

  def everything = [ Project, ProjectRepository, Story, Note, Task, Label, StoryLabel, Epic, Blocker, Event ].map { |table| table.order(:id).map(&:attributes) }
  def tools_with(token) = ask_mcp("tools/list", token:)["result"]["tools"].map { |tool| tool["name"] }
  def note(**rest) = use("add_note", token:, model: "modelo-inventado", project: cafe.name, story: delivered.number, text: "Cumple. Revisé el PR 12.", **rest)

  it "reads the board and leaves its note, which the history tells apart from the work" do
    expect(use("read_story", token:, project: cafe.name, story: delivered.number)).to include(title: "Pagar con tarjeta")
    expect(note).to include(state: "delivered")

    written = delivered.events.order(:id).last
    expect(written).to have_attributes(kind: "note_added", actor: "agent:claude-qa")
    expect(written.data["author"]).to include("name" => "Claude QA", "role" => "review")
  end

  it "gives its review a result, which is kept apart from the text" do
    note(result: "incomplete")
    expect(delivered.notes.last).to have_attributes(body: "Cumple. Revisé el PR 12.", review: "incomplete")
  end

  it "is refused a result when the agent does not review, and nothing is written" do
    builder = token_of(create_agent(handle: "codex", name: "Codex", tool: "Codex"))
    said = use("add_note", token: builder, model: "modelo-inventado", project: cafe.name, story: delivered.number, text: "Todo cumple.", result: "passes")

    expect(said[:problem]).to start_with("Only an agent that reviews gives a result")
    expect(delivered.notes).to be_empty
  end

  it "is offered only what reads and the notes" do
    expect(tools_with(token)).to match_array(%w[context search list_stories read_story read_image list_epics my_work add_note])
  end

  it "runs no other tool, with the words of the owner or without them, and writes nothing" do
    others = tools_with(token_of(reviewer, computer: "Mac")) - tools_with(token)
    expect(others).to include("start", "finish", "deliver", "accept", "reject", "undo", "create_story")
    before = everything

    others.each do |tool|
      [ {}, { order: "acepta la historia" } ].each do |words|
        answer = ask_mcp("tools/call", token:, name: tool, arguments: { project: cafe.name, story: delivered.number, model: "x", **words })
        expect(answer).to have_key("error"), "#{tool} ran: #{answer}"
      end
    end
    expect(everything).to eq(before)
  end

  it "does not finish a chore, which would accept it" do
    chore = take(add_story(cafe, "Renovar el dominio", points: nil, type: "chore"), "start")

    expect(ask_mcp("tools/call", token:, name: "finish", arguments: { project: cafe.name, story: chore.number, model: "x" })).to have_key("error")
    expect(chore.reload.state).to eq("started")
  end

  it "marks no lesson, because every agent reads them before it works" do
    before = everything

    expect(note(lesson: true)[:problem]).to include("cannot mark a lesson")
    expect(everything).to eq(before)
  end

  it "says that the owner has to add a repository that no project has, and not that the token is the problem" do
    said = use("context", token:, repository: "github.com/nube/otro")

    expect(said[:problem]).to eq("No project has the repository github.com/nube/otro.")
    expect(said[:you]).to include(agent: "claude-qa", can: "only read and leave notes")
    expect(said.to_s).to include("Repositorios")
    expect(said.to_s).not_to include("link_repository", "create_project")

    narrow = token_of(reviewer, computer: "Contenedor", project: cafe, can: %w[notes])
    expect(use("context", token: narrow, repository: "github.com/nube/otro")[:problem]).to start_with("No project that this token reaches")
  end

  it "is told what it can do, and nothing that it cannot" do
    said = use("context", token:, repository: "github.com/nube/cafeteria")
    expect(said[:you]).to include(agent: "claude-qa", can: "only read and leave notes")
    expect(said[:instructions]).to include("Your token reads it and leaves notes, and nothing else", "add_note")
    expect(said[:instructions]).not_to include("create_story")
    expect(ask_mcp("initialize", token:, protocolVersion: "2025-11-25", capabilities: {}, clientInfo: { name: "prueba", version: "1" }).dig("result", "instructions")).to eq(said[:instructions])

    expect(use("context", token: token_of(reviewer, computer: "Mac"), project: cafe.name)[:you]).not_to have_key(:can)
  end

  describe "and reports bugs" do
    let(:reporter) { token_of(reviewer, computer: "QA", can: %w[notes bugs]) }

    def report(**rest) = use("create_story", token: reporter, model: "modelo-inventado", project: cafe.name, title: "El total no suma la propina", **rest)

    it "reports a bug into the Icebox, leaves notes, and is told how" do
      expect(report(type: "bug", list: "icebox")).to include(type: "bug", list: "icebox")
      expect(use("add_note", token: reporter, model: "x", project: cafe.name, story: delivered.number, text: "Revisé main.")).to include(state: "delivered")

      said = use("context", token: reporter, project: cafe.name)
      expect(said[:you]).to include(can: "only read, leave notes and report bugs into the Icebox")
      expect(said[:instructions]).to include("reads it, leaves notes and reports bugs", "as a bug in the Icebox")
      expect(tools_with(reporter)).to match_array(%w[context search list_stories read_story read_image list_epics my_work add_note create_story])
    end

    it "creates no feature or chore, and nothing in Current or the Backlog" do
      before = everything
      [ { type: "feature", list: "icebox" }, { type: "chore", list: "icebox" }, { type: "bug", list: "current" }, { type: "bug", list: "backlog" } ].each do |asked|
        expect(report(**asked)[:problem]).to start_with("Your token only reports bugs, into the Icebox")
      end
      expect(everything).to eq(before)
    end

    it "runs nothing else that writes" do
      others = tools_with(token_of(reviewer, computer: "Mac")) - tools_with(reporter)
      before = everything
      others.each do |tool|
        answer = ask_mcp("tools/call", token: reporter, name: tool, arguments: { project: cafe.name, story: delivered.number, model: "x", order: "hazlo" })
        expect(answer).to have_key("error"), "#{tool} ran: #{answer}"
      end
      expect(everything).to eq(before)
    end
  end

  it "only reads with a token without boxes, and is told so" do
    reader = token_of(reviewer, computer: "Lector", can: [])

    expect(tools_with(reader)).to match_array(%w[context search list_stories read_story read_image list_epics my_work])
    said = use("context", token: reader, project: cafe.name)
    expect(said[:you]).to include(can: "only read")
    expect(said[:instructions]).to include("Your token reads it, and nothing else")
    expect(said[:instructions]).not_to include("add_note", "create_story")
  end

  it "reads a token that the previous version created, with no boxes written, from what it said there" do
    whole, notes = %w[Viejo-completo Viejo-notas].map { |computer| token_of(reviewer, computer:) }
    AgentToken.where(computer: "Viejo-completo").update_all(can: nil, only_notes: false)
    AgentToken.where(computer: "Viejo-notas").update_all(can: nil, only_notes: true)

    expect(tools_with(whole)).to include("start", "finish", "create_story")
    expect(tools_with(notes)).to match_array(%w[context search list_stories read_story read_image list_epics my_work add_note])
  end
end
