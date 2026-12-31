require "rails_helper"

RSpec.describe "Cycle y Review", type: :request do
  let(:monday) { Time.zone.local(2026, 12, 7, 9) }
  let(:cafe) { create_project }
  let(:garden) { create_project(name: "Huerto", space: "Personal") }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def week_row(dates) = page.css(".cycle-table tbody tr").find { |row| row.at_css("th").text.squish == dates }.css("td").map { |cell| cell.text.squish }
  def slowest = page.css("section[aria-labelledby='cycle-slowest'] tbody tr").map { |row| row.at_css("th a").text.squish }

  def last_event_of(story) = Event.where(story_id: story.id).order(:id).last

  # Three stories of this week: one plain, one whose first delivery was undone, and one archived while it waited.
  def seed_week
    plain = take(add_story(cafe, "Pagar con tarjeta guardada"), "start", now: monday)
    take(plain, "finish", "deliver", now: monday + 6.hours)
    take(plain, "accept", now: monday + 30.hours)

    undone = take(add_story(cafe, "Repetir el último pedido"), "start", now: monday)
    take(undone, "finish", "deliver", now: monday + 3.hours)
    run(:Undo, last_event_of(undone).id, now: monday + 3.5.hours).value!
    take(undone, "deliver", now: monday + 48.hours)
    take(undone, "accept", now: monday + 49.hours)

    archived = take(add_story(garden, "Regar por sectores"), "start", now: monday)
    take(archived, "finish", "deliver", now: monday + 2.hours)
    run(:Archive, archived.id, now: monday + 3.hours).value!
    run(:Restore, archived.id, now: monday + 51.hours).value!
    take(archived, "accept", now: monday + 52.hours)
  end

  it "gives the median of each stage of the week, leaving out what was undone and the time archived" do
    seed_week
    get cycle_path

    expect(week_row("7–13 dic")).to eq([ "6 h 3 entregas", "2 h 3 decisiones", "—" ])
    expect(week_row("30 nov–6 dic")).to eq(%w[— — —])
  end

  it "lists the slowest stories first, with their time in each stage" do
    seed_week
    get cycle_path

    expect(slowest).to eq([ "#2Repetir el último pedido", "#1Pagar con tarjeta guardada", "#1Regar por sectores" ])
    expect(page.at_css("section[aria-labelledby='cycle-slowest'] tbody tr").css("td").map(&:text)).to eq([ "2 d", "1 h", "—", "0" ])
  end

  it "measures a rejected story until it is delivered again, and counts its rejects" do
    story = take(add_story(cafe), "start", now: monday)
    take(story, "finish", "deliver", now: monday + 1.hour)
    take(story, "reject", now: monday + 2.hours)
    take(story, "finish", "deliver", now: monday + 7.hours)
    get cycle_path

    expect(week_row("7–13 dic")).to eq([ "1 h 1 entrega", "1 h 1 decisión", "5 h 1 reentrega" ])
    expect(page.at_css("section[aria-labelledby='cycle-slowest'] tbody tr").css("td").map(&:text).last).to eq("1")
  end

  it "counts each delivery that waited for a decision, also two of one story" do
    story = take(add_story(cafe), "start", now: monday)
    take(story, "finish", "deliver", now: monday + 1.hour)
    take(story, "reject", now: monday + 2.hours)
    take(story, "finish", "deliver", now: monday + 3.hours)
    take(story, "accept", now: monday + 6.hours)
    get cycle_path

    expect(week_row("7–13 dic")[1]).to eq("2 h 2 decisiones")
  end

  it "leaves out what an import replayed, which took no time" do
    story = add_story(cafe)
    %i[Start Finish Deliver].each { |step| run(step, story.id, now: monday, actor: Actor::IMPORT).value! }
    take(story, "accept", now: monday + 5.hours)
    get cycle_path

    expect(week_row("7–13 dic")).to eq(%w[— — —])
  end

  it "narrows to a space, and to one project" do
    seed_week
    get cycle_path(space_id: garden.space.id)
    expect(slowest).to eq([ "#1Regar por sectores" ])

    get cycle_path(project_id: cafe.id)
    expect(slowest).to eq([ "#2Repetir el último pedido", "#1Pagar con tarjeta guardada" ])
    expect(page.at_css(".strip strong").text).to eq("Cafetería Nube")
  end

  it "is a view of My work, and says what fills it while it is empty" do
    get root_path
    get page.at_css("a[aria-label='Cycle y Review']")["href"]

    expect(page.at_css(".sidebar a[aria-current='page']")["aria-label"]).to eq("Cycle y Review")
    expect(page.css(".panel-empty").map(&:text).join).to include("Nada espera tu decisión", "ninguna historia terminó una etapa")
  end

  describe "by agent and model" do
    let(:claude) { Actor.agent("claude", name: "Claude", tool: "Claude Code", role: "implementation", model: "modelo-a") }
    let(:codex) { Actor.agent("codex", name: "Codex", tool: "Codex", role: "implementation", model: "modelo-b") }

    def tallies = page.css("section[aria-labelledby='cycle-agents'] tbody tr").map { |row| row.css("th, td").map { |cell| cell.text.squish } }

    def built_by(agent, title, at: monday)
      story = add_story(cafe, title, panel: "current")
      %i[Start Finish].each { |step| run(step, story.id, actor: agent, now: at).value! }
      take(story, "deliver", now: at + 1.hour)
    end

    it "counts what each one finished and was delivered, rejected or accepted at the first try, and not an accept undone" do
      take(built_by(claude, "Pagar con tarjeta guardada"), "accept", now: monday + 2.hours)
      rejected = take(built_by(claude, "Repetir el último pedido"), "reject", now: monday + 2.hours)
      run(:Finish, rejected.id, actor: codex, now: monday + 5.hours).value!
      take(rejected, "deliver", "accept", now: monday + 6.hours)
      undone = take(built_by(codex, "Propina sugerida"), "accept", now: monday + 2.hours)
      undo(undone)
      get cycle_path

      expect(tallies).to eq([ [ "Claude", "modelo-a", "2", "1", "1" ], [ "Codex", "modelo-b", "2", "0", "0" ] ])
    end

    it "counts a chore, which the Finish of an agent delivers" do
      chore = add_story(cafe, "Rotar las llaves", type: "chore", points: nil)
      %i[Start Finish].each { |step| run(step, chore.id, actor: claude, now: monday).value! }
      take(chore, "accept", now: monday + 1.hour)
      get cycle_path

      expect(tallies).to eq([ [ "Claude", "modelo-a", "1", "0", "1" ] ])
    end

    def undo(story) = run(:Undo, Event.where(story_id: story.id).order(:id).last.id, now: monday + 3.hours).value!
  end

  describe "what waits for the owner's decision" do
    let(:qa) { Actor.agent("claude-qa", name: "Claude QA", tool: "Claude Code") }

    def waiting(panel) = page.css("section[aria-labelledby='cycle-#{panel}'] tbody tr").map { |row| row.css("th, td").map { |cell| cell.text.squish } }

    def review(story, result, now:)
      run(:WriteNote, story.id, body: "Revisé main.", review: result, actor: qa, now:).value!
    end

    it "counts from the last delivery, so a rejected story waits from when it came back" do
      story = take(add_story(cafe, "Pagar con tarjeta guardada"), "start", now: monday)
      take(story, "finish", "deliver", now: monday + 1.hour)
      take(story, "reject", now: monday + 2.hours)
      take(story, "finish", "deliver", now: monday + 24.hours)
      get cycle_path

      expect(waiting("delivered")).to eq([ [ "#1Pagar con tarjeta guardada Cafetería Nube", "2 d desde el 8 dic", "Sin revisión" ] ])
    end

    it "shows a review given after the last delivery, and ignores one from before it" do
      story = take(add_story(cafe, "Pagar con tarjeta guardada"), "start", now: monday)
      take(story, "finish", "deliver", now: monday + 1.hour)
      review(story, "passes", now: monday + 2.hours)
      take(story, "reject", now: monday + 3.hours)
      take(story, "finish", "deliver", now: monday + 24.hours)
      get cycle_path
      expect(waiting("delivered").first.last).to eq("Sin revisión")

      review(story, "fails", now: monday + 25.hours)
      get cycle_path
      expect(waiting("delivered").first.last).to eq("❌ No cumple")
      expect(page.at_css(".cycle-review")["href"]).to end_with("#note-#{Note.where(story_id: story.id).maximum(:id)}")
    end

    it "leaves out what an archived project left in Delivered" do
      take(add_story(garden, "Regar por sectores"), "start", "finish", "deliver", now: monday)
      take(add_story(cafe, "Pagar con tarjeta guardada"), "start", "finish", "deliver", now: monday)
      garden.archive
      get cycle_path

      expect(waiting("delivered").map(&:first)).to eq([ "#1Pagar con tarjeta guardada Cafetería Nube" ])
    end

    it "puts the one that waits longest first" do
      take(add_story(cafe, "Repetir el último pedido"), "start", "finish", "deliver", now: monday + 5.hours)
      take(add_story(cafe, "Pagar con tarjeta guardada"), "start", "finish", "deliver", now: monday)
      get cycle_path

      expect(waiting("delivered").map(&:first)).to eq([ "#2Pagar con tarjeta guardada Cafetería Nube", "#1Repetir el último pedido Cafetería Nube" ])
    end

    it "lists a chore that an agent finished, with its review" do
      chore = take(add_story(cafe, "Rotar las llaves", type: "chore", points: nil), "start", now: monday)
      run(:Finish, chore.id, actor: Actor.agent("claude", name: "Claude"), now: monday).value!
      review(chore, "fails", now: monday + 1.hour)
      get cycle_path

      expect(waiting("delivered")).to eq([ [ "#1Rotar las llaves Cafetería Nube", "3 d desde el 7 dic", "❌ No cumple" ] ])
    end

    it "lists what is Finished and waits for a deploy, and leaves out a chore, which the owner's Finish accepts" do
      take(add_story(cafe, "Pagar con tarjeta guardada"), "start", "finish", now: monday)
      take(add_story(cafe, "Rotar las llaves", type: "chore", points: nil), "start", "finish", now: monday)
      get cycle_path

      expect(waiting("finished")).to eq([ [ "#1Pagar con tarjeta guardada Cafetería Nube", "3 d desde el 7 dic" ] ])
    end
  end

  it "leaves a paused project out of what waits, as My work does, unless the owner chose that project" do
    take(add_story(garden, "Regar por sectores"), "start", "finish", "deliver")
    garden.pauses.create!(paused_on: Date.current)

    waiting = -> { page.at_css("section[aria-labelledby='cycle-delivered']").text }
    get cycle_path
    expect(waiting.call).not_to include("Regar por sectores")
    get cycle_path(project_id: garden.id)
    expect(waiting.call).to include("Regar por sectores")
  end
end
