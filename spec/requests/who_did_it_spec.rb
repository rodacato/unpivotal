require "rails_helper"

RSpec.describe "Who did it", type: :request do
  let(:thursday) { BoardHelper::THURSDAY }
  let(:claude) { Actor.agent("claude", name: "Claude", tool: "Claude Code", role: "implementation", model: "modelo-inventado") }
  let(:codex) { Actor.agent("codex", name: "Codex", tool: "Codex", role: "review") }
  let(:project) { create_project }
  let(:story) { add_story(project, "Repetir el último pedido") }

  before do
    create_owner
    travel_to thursday
    log_in
    run(:Start, story.id, actor: claude)
    run(:WriteNote, story.id, body: "Falta un producto agotado.", actor: claude)
  end

  def note = page.at_css(".note > .label").text.squish
  def history = page.css(".history li").map { |line| line.text.squish }

  it "is on the board, in My work and where the owner left off, without the model" do
    [ project_path(project), root_path ].each do |path|
      get path
      expect(row(story).at_css(".row-agent").text).to eq("Claude · Implementación")
      expect(page.at_css(".left-off").text).to include("hoy 10:00 · Claude · Implementación")
      expect(response.body).not_to include("modelo-inventado")
    end
  end

  it "is in the history, with the model that it declared" do
    run(:Finish, story.id)
    get page_of(story)

    expect(history.first).to end_with("Finish")
    expect(history).to include(/Start\s?Claude · Implementación · modelo declarado: modelo-inventado\z/)
  end

  it "stays with the one whose step was not undone" do
    finished = run(:Finish, story.id, actor: codex).value!
    get project_path(project)
    expect(row(story).at_css(".row-agent").text).to eq("Codex · Revisión")

    run(:Undo, finished.id)
    get project_path(project)
    expect(row(story).at_css(".row-agent").text).to eq("Claude · Implementación")
  end

  it "does not name the owner on their own board" do
    mine = take(add_story(project, "Pagar con tarjeta"), "start")
    run(:WriteNote, mine.id, body: "Mía")
    get page_of(mine)

    expect(note).to eq("Dónde me quedé hoy 10:00")
    get project_path(project)
    expect(row(mine).at_css(".row-agent")).to be_nil
  end

  it "signs a note, and says who corrected it" do
    get page_of(story)
    expect(note).to eq("Dónde me quedé hoy 10:00 · Claude · Implementación")

    run(:CorrectNote, story.notes.first.id, body: "Falta uno agotado.", was: "Falta un producto agotado.")
    get page_of(story)
    expect(note).to end_with("· Claude · Implementación, corregida por ti")
  end

  it "is in the summary, and not in the text to copy" do
    run(:Finish, story.id, actor: codex)
    get summary_path(day: "2026-12-10")

    expect(page.at_css(".row-agent").text).to eq("Claude · Implementación, Codex · Revisión")
    expect(page.at_css(".row-note").text).to start_with("Nota de Claude a las 10:00:")
    expect(page.at_css("textarea").text).to include("Start · Nota · Finish")
    expect(page.at_css("textarea").text).not_to include("Claude", "Codex")
  end

  it "keeps the name and the role of that day" do
    agent = Agent.create!(handle: "claude", name: "Claude", tool: "Claude Code", role: "implementation")
    run(:Finish, story.id, actor: agent.actor(model: " modelo\n-inventado "))
    agent.update!(name: "Otro", role: "review")
    get page_of(story)

    expect(history.first).to end_with("Claude · Implementación · modelo declarado: modelo -inventado")
  end

  it "is still of the agent that worked on it after the owner delivers and rejects it" do
    run(:Finish, story.id, actor: claude)
    run(:Deliver, story.id)
    run(:Reject, story.id, reason: "Falta el recibo")

    get project_path(project)
    expect(row(story).at_css(".row-agent").text).to eq("Claude · Implementación")
  end

  it "is of the agent that finished a chore after the owner rejects it, and not of who started it" do
    chore = take(add_story(project, "Rotar las llaves", panel: "current", type: "chore", points: nil), "start")
    run(:Finish, chore.id, actor: claude).value!
    run(:Reject, chore.id, reason: "Falta una").value!

    get project_path(project)
    expect(row(chore).at_css(".row-agent").text).to eq("Claude · Implementación")
  end
end
