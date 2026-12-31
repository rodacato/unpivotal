require "rails_helper"

RSpec.describe "Moving a project to another space", type: :request do
  let!(:rod) { create_project(name: "Taller", space: "Personal", repositories: [ "github.com/nube/taller" ]) }
  let!(:garden) { create_project(name: "Huerto", space: "Personal") }
  let!(:workbench) { Space.create!(name: "Workbench") }
  let(:personal) { garden.space }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def move(project = rod, to: workbench)
    get edit_project_path(project)
    submit(page.at_css("form[action='#{project_space_path(project)}']"), _method: "patch", space_id: to.id)
  end

  def settings = page.at_css("[aria-labelledby=space]").text.squish

  it "keeps its address, stories, numbers and repositories, and shows it in the new space" do
    story = take(add_story(rod), "start")
    before = [ story.attributes, story.events.map(&:attributes), rod.repositories.map(&:address), rod.reload.next_number ]
    move

    expect(request.path).to eq(project_path(rod))
    expect(notice).to include("Taller ahora está en Workbench, con toda su historia.")
    expect(rod.reload.space).to eq(workbench)
    expect([ story.reload.attributes, story.events.map(&:attributes), rod.repositories.map(&:address), rod.next_number ]).to eq(before)
  end

  it "takes its past to the summary of the new space, and out of the one it left" do
    take(add_story(rod, "Afilar"), "start", "finish", "deliver", "accept", now: BoardHelper::THURSDAY - 1.day)
    move

    get summary_path(space_id: workbench.id)
    expect(page.at_css("section.panel").text).to include("Afilar")
    get summary_path(space_id: personal.id)
    expect(page.at_css("section.panel").text).not_to include("Afilar")
  end

  it "stays while an open story waits for one of another project, either way, and names them" do
    mine, theirs = add_story(rod), add_story(garden)
    run(:BlockBy, mine.id, blocking_id: theirs.id).value!
    run(:BlockBy, add_story(garden).id, blocking_id: add_story(rod).id).value!
    move

    expect(rod.reload.space).to eq(personal)
    expect(request.path).to eq(edit_project_path(rod))
    expect(page.text).to include("Quítalos primero: #1 espera a Huerto #1 y Huerto #2 espera a #2.")
  end

  it "ends a blocker that was only paused, so undoing the accept never ties two spaces" do
    mine, theirs = add_story(rod), take(add_story(garden), "start", "finish", "deliver")
    run(:BlockBy, mine.id, blocking_id: theirs.id).value!
    accepted = run(:Accept, theirs.id).value!
    move

    expect(rod.reload.space).to eq(workbench)
    expect(run(:Undo, accepted.id)).to be_success
    expect(mine.reload.facts.blocked).to be(false)
    expect(mine.events.last.kind).to eq("unblocked")
  end

  it "changes nothing when it is already there, as an old page may ask" do
    mine, theirs = add_story(rod), take(add_story(garden), "start", "finish", "deliver")
    run(:BlockBy, mine.id, blocking_id: theirs.id).value!
    run(:Accept, theirs.id).value!

    expect { patch project_space_path(rod), params: { space_id: personal.id } }.not_to(change { [ Event.count, Blocker.not_ended.count ] })
    expect(rod.reload.space).to eq(personal)
  end

  it "is not named by the past summaries of the other space, on the page or in the copy" do
    monday, tuesday = BoardHelper::THURSDAY - 3.days, BoardHelper::THURSDAY - 2.days
    waiting = take(add_story(garden, "Regar", now: monday), "start", now: monday)
    blocker = run(:BlockBy, waiting.id, blocking_id: add_story(rod, now: monday).id, now: monday).value!
    run(:Unblock, blocker.data["blocker_id"], now: tuesday).value!
    move

    get summary_path(space_id: personal.id, day: monday.to_date.iso8601)
    expect(page.at_css("section.panel").text).to include("Regar", "Una historia de otro espacio")
    expect(page.at_css("section.panel").text + page.at_css("textarea").text).not_to include("Taller")
    get summary_path(day: monday.to_date.iso8601)
    expect(page.at_css("textarea").text).to include("Taller #1")
  end

  it "counts no progress for the blockers that it ends, and says that the change of space ended them" do
    monday = BoardHelper::THURSDAY - 3.days
    mine = add_story(rod, "Afilar", now: monday)
    theirs = take(add_story(garden, "Regar", now: monday), "start", "finish", "deliver", now: monday)
    run(:BlockBy, mine.id, blocking_id: theirs.id, now: monday).value!
    run(:Accept, theirs.id, now: monday).value!
    move

    get summary_path(day: Date.current.iso8601)
    expect(page.at_css("section.panel").text).not_to include("Afilar")
    travel 1.day
    get summary_path
    expect(page.at_css("section.panel").text.squish).to start_with("Lunes 7 dic")
    get project_path(rod, open: mine.id)
    expect(page.text).to include("por el cambio de espacio")
  end

  it "takes its stories out of the search of the space it left, also by a number they had there" do
    story = add_story(garden, "Regar")
    run(:ChangeProject, story.id, project_id: rod.id).value!
    2.times { add_story(rod) }
    old = StoryAlias.find_by!(story:)
    move

    found = lambda do |path, **where|
      post search_path, params: { text: "##{old.number} regar", **where }
      get path
      page.css(".row-found").text
    end
    expect(found.(search_path(space_id: personal.id))).to be_empty
    expect(found.(search_path)).to include("Regar")
    expect(found.(project_path(garden, searching: 1), project_id: garden.id)).to include("Regar")
  end

  it "keeps the blockers between its own stories and those that are a sentence" do
    first, second = add_story(rod), add_story(rod)
    run(:BlockBy, first.id, blocking_id: second.id).value!
    run(:Block, second.id, reason: "Espera los precios").value!
    move

    expect(rod.reload.space).to eq(workbench)
    expect([ first, second ].map { |story| story.reload.facts.blocked }).to eq([ true, true ])
  end

  it "stays when the new space has a project with its name" do
    create_project(name: "taller", space: "Workbench")
    move

    expect(rod.reload.space).to eq(personal)
    expect(page.text).to include("Workbench ya tiene un proyecto que se llama Taller.")
  end

  it "does not let an undo take a story back to a project that is now in another space" do
    story = add_story(rod)
    moved = run(:ChangeProject, story.id, project_id: garden.id).value!
    move

    expect(run(:Undo, moved.id)).to refused(:other_space)
    expect(story.reload.project).to eq(garden)
  end

  it "says before which tokens stop and start seeing it, and then they do" do
    agent = create_agent
    old = AgentToken.issue(agent, computer: "Casa", space: personal)
    new = AgentToken.issue(agent, computer: "Oficina", space: workbench)
    get edit_project_path(rod)
    expect(settings).to include("Dejan de verlo, porque su token es de este espacio: #{agent.name} (Casa).", "En Workbench empiezan a verlo: #{agent.name} (Oficina).")

    move
    expect(old.projects).to contain_exactly(garden)
    expect(new.projects).to contain_exactly(rod)
  end

  it "offers no move while there is no other space" do
    workbench.destroy!
    get edit_project_path(rod)

    expect(settings).to include("Para moverlo, crea antes otro espacio")
    expect(page.at_css("form[action='#{project_space_path(rod)}']")).to be_nil
  end

  describe "and then a purge" do
    let!(:story) { take(add_story(rod, "Afilar"), "start") }
    let!(:came) { add_story(garden, "Regar") }

    before do
      run(:ChangeProject, came.id, project_id: rod.id).value!
      move
    end

    it "of the space it left leaves its history whole, also of a story that came from a purged project" do
      expect { Stories::Adapters::Purge.new(personal).call }.not_to(change { Event.where(story: [ story, came ]).order(:id).map(&:attributes) })

      expect(Space.pluck(:name)).to eq([ "Workbench" ])
      expect(StoryAlias.count).to eq(0)
      get page_of(came.reload)
      expect(page.text).to include("Antes era un proyecto purgado #1")
    end

    it "of the new space takes its history, also from before the move" do
      Stories::Adapters::Purge.new(workbench).call

      expect(Event.count).to eq(0)
      expect(Project.pluck(:name)).to eq([ "Huerto" ])
    end
  end
end
