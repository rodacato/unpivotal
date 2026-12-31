require "domain_helper"

RSpec.describe Stories::Domain::Rules do
  let(:today) { Date.new(2026, 12, 10) }

  def story(**facts) = Stories::Domain::Facts.new(id: 142, estimate: 3, **facts)
  def bug(**facts) = story(type: "bug", estimate: nil, **facts)
  def chore(**facts) = story(type: "chore", estimate: nil, **facts)
  def release(**facts) = story(type: "release", estimate: nil, **facts)
  def refused(reason) = eq(Stories::Domain::Refusal.new(reason))

  describe "the path" do
    it "goes from Unstarted to Accepted one step at a time" do
      started = described_class.start(story).story
      finished = described_class.finish(started, actor: Actor::OWNER, today:).story
      delivered = described_class.deliver(finished).story
      accepted = described_class.accept(delivered, actor: Actor::OWNER, today:).story

      expect([ started, finished, delivered, accepted ].map(&:state)).to eq(%w[started finished delivered accepted])
      expect(accepted.accepted_on).to eq(today)
    end

    it "refuses every step from a state that is not its own" do
      steps = {
        "unstarted" => ->(from) { described_class.start(from) },
        "started" => ->(from) { described_class.finish(from, actor: Actor::OWNER, today:) },
        "finished" => ->(from) { described_class.deliver(from) },
        "delivered" => ->(from) { described_class.accept(from, actor: Actor::OWNER, today:) }
      }

      steps.each do |right, step|
        (Stories::Domain::Facts::STATES - [ right ]).each { |state| expect(step.call(story(state:))).to refused(:wrong_state) }
      end
    end

    it "offers the step that each state allows" do
      offered = Stories::Domain::Facts::STATES.to_h { |state| [ state, described_class.next_steps(story(state:)) ] }

      expect(offered).to eq("unstarted" => %w[start], "started" => %w[finish], "finished" => %w[deliver],
                            "delivered" => %w[accept reject], "accepted" => [])
    end

    it "offers nothing to an idea of the Icebox or to an archived story" do
      expect(described_class.next_steps(story(list: "icebox"))).to be_empty
      expect(described_class.next_steps(story(archived: true))).to be_empty
    end

    it "accepts a chore when it is finished" do
      expect(described_class.finish(chore(state: "started"), actor: Actor::OWNER, today:))
        .to have_attributes(event: "accepted", story: have_attributes(state: "accepted", accepted_on: today))
    end

    it "takes a release straight to Accepted, and only from the Backlog" do
      expect(described_class.accept(release, actor: Actor::OWNER, today:).story.state).to eq("accepted")
      expect(described_class.accept(release(list: "icebox"), actor: Actor::OWNER, today:)).to refused(:wrong_state)
      expect(described_class.start(release)).to refused(:wrong_state)
    end

    it "asks before finishing a story with open tasks, of any type" do
      [ story(state: "started"), bug(state: "started"), chore(state: "started") ].each do |started|
        expect(described_class.finish(started, actor: Actor::OWNER, today:, open_tasks: 1)).to refused(:tasks_open)
      end
    end

    it "finishes with open tasks once the owner says so" do
      finished = described_class.finish(story(state: "started"), actor: Actor::OWNER, today:, open_tasks: 2, despite_open_tasks: true)

      expect(finished.story.state).to eq("finished")
    end

    it "never lets an agent finish with open tasks, even with the words of the owner" do
      [ Actor.agent("claude"), Actor.agent("claude", order: "termínala") ].each do |actor|
        expect(described_class.finish(story(state: "started"), actor:, today:, open_tasks: 1, despite_open_tasks: true)).to refused(:tasks_open)
      end
    end

    it "lets only the owner accept, whatever the type" do
      [ Actor.agent("claude"), Actor::IMPORT, Actor.new(id: nil), Actor.new(id: "") ].each do |actor|
        expect(described_class.accept(story(state: "delivered"), actor:, today:)).to refused(:only_the_owner_accepts)
        expect(described_class.accept(release, actor:, today:)).to refused(:only_the_owner_accepts)
      end
    end
  end

  describe "creating" do
    def create(title: "Pedir a domicilio", type: "feature", panel: "icebox", points: nil, description: "")
      described_class.create(title:, type:, panel:, points:, description:)
    end

    it "takes a title of 250 characters and a description of 20,000, and refuses one more" do
      expect(create(title: "a" * 250, description: "b" * 20_000)).to have_attributes(place: :top)
      expect(create(title: "a" * 251)).to refused(:title_too_long)
      expect(create(description: "b" * 20_001)).to refused(:description_too_long)
    end

    it "needs only a title in the Icebox, and goes on top" do
      expect(create).to have_attributes(place: :top, story: have_attributes(list: "icebox", estimate: nil, state: "unstarted"))
      [ " ", "\u00A0", "\u3000\n" ].each { |title| expect(create(title:)).to refused(:title_missing) }
    end

    it "needs an estimate for a feature of the plan" do
      %w[current backlog].each { |panel| expect(create(panel:)).to refused(:needs_estimate) }
      expect(create(panel: "current", points: 2)).to have_attributes(place: :top, story: have_attributes(list: "current", estimate: 2))
      expect(create(panel: "backlog", points: 2).place).to eq(:end)
      expect(create(panel: "backlog", type: "bug").story.list).to eq("backlog")
    end

    it "gives no points to what is not a feature" do
      expect(create(type: "chore", points: 5).story.estimate).to be_nil
    end
  end

  describe "starting" do
    it "puts a story from another list at the top of Current" do
      %w[icebox backlog].each do |list|
        expect(described_class.start(story(list:))).to have_attributes(place: :top, story: have_attributes(list: "current"))
      end
    end

    it "takes a story of Current to the end of those started" do
      expect(described_class.start(story(list: "current")).place).to eq(:end)
    end

    it "needs an estimate for a feature, and none for a bug or a chore" do
      expect(described_class.start(story(estimate: nil, list: "icebox"))).to refused(:needs_estimate)
      expect(described_class.start(bug).story.state).to eq("started")
      expect(described_class.start(chore).story.state).to eq("started")
    end

    it "starts a story that was given zero points when the scale had it" do
      expect(described_class.start(story(estimate: 0)).story.state).to eq("started")
    end
  end

  describe "rejecting" do
    it "returns the story to Started with the reason" do
      change = described_class.reject(story(state: "delivered"), reason: " Falta el caso vacío. ", actor: Actor::OWNER)

      expect(change.story).to have_attributes(state: "started", rejection_reason: "Falta el caso vacío.")
    end

    it "needs a reason" do
      expect(described_class.reject(story(state: "delivered"), reason: "  ", actor: Actor::OWNER)).to refused(:reason_missing)
    end

    it "keeps the reason until the next Finish" do
      rejected = story(state: "started", rejection_reason: "Falta algo.")

      expect(described_class.estimate(rejected, points: 5, actor: Actor::OWNER).story.rejection_reason).to eq("Falta algo.")
      expect(described_class.finish(rejected, actor: Actor::OWNER, today:).story.rejection_reason).to be_nil
    end
  end

  describe "estimating" do
    it "takes only the points of the scale" do
      expect(described_class.estimate(story, points: 8, actor: Actor::OWNER).story.estimate).to eq(8)
      [ 0, 4, 13, -1, nil ].each { |points| expect(described_class.estimate(story, points:, actor: Actor::OWNER)).to refused(:unknown_estimate) }
    end

    it "is only for features, and never after Accept" do
      expect(described_class.estimate(bug, points: 1, actor: Actor::OWNER)).to refused(:only_features_have_points)
      expect(described_class.estimate(story(state: "accepted"), points: 1, actor: Actor::OWNER)).to refused(:accepted_is_frozen)
    end
  end

  describe "changing the type" do
    it "drops the points when it stops being a feature" do
      expect(described_class.change_type(story, type: "bug").story).to have_attributes(type: "bug", estimate: nil)
    end

    it "changes nothing when a delivered chore is asked to be a chore" do
      expect(described_class.change_type(chore(state: "delivered"), type: "chore")).to refused(:already_so)
    end

    it "asks for points when a bug of the plan becomes a feature" do
      expect(described_class.change_type(bug, type: "feature")).to refused(:needs_estimate)
      expect(described_class.change_type(bug, type: "feature", points: 2).story).to have_attributes(type: "feature", estimate: 2)
      expect(described_class.change_type(bug(list: "icebox"), type: "feature").story.estimate).to be_nil
    end

    it "refuses a type that has no such state" do
      expect(described_class.change_type(story(state: "finished"), type: "chore")).to refused(:too_late_for_that_type)
      expect(described_class.change_type(story(state: "delivered"), type: "chore")).to refused(:too_late_for_that_type)
      expect(described_class.change_type(story(state: "started"), type: "release")).to refused(:too_late_for_that_type)
    end

    it "is frozen after Accept" do
      expect(described_class.change_type(story(state: "accepted"), type: "bug")).to refused(:accepted_is_frozen)
    end
  end

  describe "moving" do
    let(:lists) { Stories::Domain::Lists.new }

    it "needs an estimate to enter the Backlog" do
      idea = story(list: "icebox", estimate: nil)

      expect(described_class.move(idea, to: "backlog", place: :end, lists:)).to refused(:needs_estimate)
      expect(described_class.move(idea, to: "icebox", place: :top, lists:).place).to eq(:top)
    end

    it "takes the points of an idea in the same move, and checks them" do
      idea = story(list: "icebox", estimate: nil)

      expect(described_class.move(idea, to: "backlog", place: :end, points: 3, lists:).story).to have_attributes(list: "backlog", estimate: 3)
      expect(described_class.move(idea, to: "backlog", place: :end, points: 4, lists:)).to refused(:unknown_estimate)
      expect(described_class.move(story(type: "bug", estimate: nil, list: "icebox"), to: "backlog", place: :end, points: 3, lists:)).to refused(:only_features_have_points)
    end

    it "keeps what is in progress inside Current, and leaves it Unstarted outside" do
      %w[started finished delivered].each do |state|
        moving = story(state:, list: "current")

        expect(described_class.move(moving, to: "current", place: :top, lists:).story.state).to eq(state)
        %w[icebox backlog].each { |to| expect(described_class.move(moving, to:, place: :top, lists:).story).to have_attributes(list: to, state: "unstarted") }
      end
    end

    it "moves nothing that was accepted" do
      expect(described_class.move(story(state: "accepted", list: "current"), to: "current", place: :top, lists:)).to refused(:accepted_stays)
    end
  end

  describe "changing project" do
    let(:home) { described_class::Home.new(project_id: 1, space_id: 10) }
    let(:other) { described_class::Home.new(project_id: 2, space_id: 10) }

    it "arrives Unstarted at the top of the Icebox of another project of its space, and can be undone" do
      change = described_class.change_project(story(state: "started", list: "current"), from: home, to: other)

      expect(change).to have_attributes(event: "changed_project", place: :top)
      expect(change.story).to have_attributes(list: "icebox", state: "unstarted", estimate: 3)
      expect(described_class::UNDOABLE).to include("changed_project")
    end

    it "never leaves its space, its project, an accept or the archive" do
      expect(described_class.change_project(story, from: home, to: other.with(space_id: 11))).to refused(:other_space)
      expect(described_class.change_project(story, from: home, to: home)).to refused(:already_there)
      expect(described_class.change_project(story(state: "accepted", list: "current"), from: home, to: other)).to refused(:accepted_stays)
      expect(described_class.change_project(story(archived: true), from: home, to: other)).to refused(:archived)
    end

    it "leaves the epic behind, which belongs to the project it left" do
      change = described_class.change_project(story(epic_id: 7), from: home, to: other)

      expect(change.story.epic_id).to be_nil
    end
  end

  describe "changing epic" do
    it "puts a story in an epic of its project, or in none, and can be undone" do
      change = described_class.change_epic(story, epic_id: 7, epics: [ 7, 8 ], actor: Actor::OWNER)

      expect(change).to have_attributes(event: "epic_changed", place: nil)
      expect(change.story.epic_id).to eq(7)
      expect(described_class.change_epic(story(epic_id: 7), epic_id: nil, epics: [ 7 ], actor: Actor::OWNER).story.epic_id).to be_nil
      expect(described_class::UNDOABLE).to include("epic_changed")
    end

    it "takes no epic of another project, none it already has, and touches no archived story" do
      expect(described_class.change_epic(story, epic_id: 9, epics: [ 7 ], actor: Actor::OWNER)).to refused(:epic_gone)
      expect(described_class.change_epic(story(epic_id: 7), epic_id: 7, epics: [ 7 ], actor: Actor::OWNER)).to refused(:already_so)
      expect(described_class.change_epic(story(archived: true), epic_id: 7, epics: [ 7 ], actor: Actor::OWNER)).to refused(:archived)
    end

    it "lets an accepted story change its epic, since only its type and points are frozen" do
      expect(described_class.change_epic(story(state: "accepted", list: "current"), epic_id: 7, epics: [ 7 ], actor: Actor::OWNER)).to have_attributes(event: "epic_changed")
    end

    it "lets an agent change the epic of an accepted or rejected story only with the words of the owner" do
      claude = Actor.agent("claude")
      [ story(state: "accepted", list: "current"), story(state: "started", list: "current", rejection_reason: "No cobra") ].each do |decided|
        expect(described_class.change_epic(decided, epic_id: 7, epics: [ 7 ], actor: claude)).to refused(:only_the_owner_regroups)
        expect(described_class.change_epic(decided, epic_id: 7, epics: [ 7 ], actor: claude.with(order: "va en Pagos"))).to have_attributes(event: "epic_changed")
      end
      expect(described_class.change_epic(story, epic_id: 7, epics: [ 7 ], actor: claude)).to have_attributes(event: "epic_changed")
    end

    it "takes a story out of the epic that was named, and of no other" do
      expect(described_class.change_epic(story(epic_id: 8), epic_id: nil, epics: [ 7, 8 ], actor: Actor::OWNER, leaving: 7)).to refused(:not_in_that_epic)
      expect(described_class.change_epic(story(epic_id: 7), epic_id: nil, epics: [ 7, 8 ], actor: Actor::OWNER, leaving: 7).story.epic_id).to be_nil
    end
  end

  it "lets an agent give the first points and not change them" do
    claude = Actor.agent("claude")
    unestimated = story(list: "icebox", estimate: nil)

    expect(described_class.estimate(unestimated, points: 3, actor: claude).story.estimate).to eq(3)
    expect(described_class.estimate(story, points: 8, actor: claude)).to refused(:only_the_owner_changes_points)
    expect(described_class.estimate(story, points: 8, actor: claude.with(order: "que sea de 8")).story.estimate).to eq(8)
  end

  describe "archiving" do
    it "can be reversed" do
      archived = described_class.archive(story).story

      expect(archived.archived).to be(true)
      expect(described_class.restore(archived).story.archived).to be(false)
    end

    it "stops everything else until the story is restored" do
      archived = { archived: true }
      lists = Stories::Domain::Lists.new

      expect(described_class.start(story(**archived))).to refused(:archived)
      expect(described_class.finish(story(state: "started", **archived), actor: Actor::OWNER, today:)).to refused(:archived)
      expect(described_class.deliver(story(state: "finished", **archived))).to refused(:archived)
      expect(described_class.accept(story(state: "delivered", **archived), actor: Actor::OWNER, today:)).to refused(:archived)
      expect(described_class.reject(story(state: "delivered", **archived), reason: "Falta", actor: Actor::OWNER)).to refused(:archived)
      expect(described_class.estimate(story(**archived), points: 1, actor: Actor::OWNER)).to refused(:archived)
      expect(described_class.change_type(story(**archived), type: "bug")).to refused(:archived)
      expect(described_class.move(story(**archived), to: "icebox", place: :top, lists:)).to refused(:archived)
    end

    it "refuses to repeat itself" do
      expect(described_class.archive(story(archived: true))).to refused(:wrong_state)
      expect(described_class.restore(story)).to refused(:wrong_state)
    end
  end

  describe "blocking" do
    it "stops a story from starting, and only warns about one in progress" do
      expect(described_class.start(story(blocked: true))).to refused(:blocked)
      expect(described_class.next_steps(story(blocked: true))).to be_empty
      expect(described_class.next_steps(story(state: "started", blocked: true))).to eq(%w[finish])
      expect(described_class.finish(story(state: "started", blocked: true), actor: Actor::OWNER, today:).story.state).to eq("finished")
    end

    it "needs a sentence, and a story that can still move" do
      expect(described_class.block(story, reason: " Espera a\n Infraestructura ")).to eq("Espera a Infraestructura")
      expect(described_class.block(story, reason: "\u00A0")).to refused(:blocker_missing)
      expect(described_class.block(story(state: "accepted"), reason: "Algo")).to refused(:accepted_is_done)
      expect(described_class.block(story(archived: true), reason: "Algo")).to refused(:archived)
    end
  end

  describe "the link to a pull request" do
    let(:url) { "https://github.com/nube/huerto/pull/49" }

    it "is set, changed and taken away" do
      linked = described_class.link_pull_request(story, url:)

      expect(linked).to have_attributes(event: "pull_request_linked", story: have_attributes(pull_request: url))
      expect(described_class.link_pull_request(linked.story, url: "#{url}0").story.pull_request).to eq("#{url}0")
      expect(described_class.link_pull_request(linked.story, url: nil).story.pull_request).to be_nil
      expect(described_class.link_pull_request(linked.story, url:)).to refused(:already_so)
    end

    it "is only an http or https address, of at most 500 characters" do
      [ "github.com/nube/huerto/pull/49", "javascript:alert(1)", "ftp://nube.mx/pr", "https:// nube.mx", "https://", "https://#{"a" * 493}" ]
        .each { |text| expect(described_class.link_pull_request(story, url: text)).to refused(:not_a_web_address) }
      expect(described_class.link_pull_request(story, url: "http://#{"a" * 493}").story.pull_request.length).to eq(500)
    end

    it "is not changed on an archived story" do
      expect(described_class.link_pull_request(story(archived: true), url:)).to refused(:archived)
    end
  end

  describe "the date of a release" do
    let(:day) { Date.new(2026, 12, 20) }

    it "is set, changed and taken away, and only a release has one" do
      dated = described_class.date_release(release, on: day)

      expect(dated).to have_attributes(event: "dated", story: have_attributes(release_on: day))
      expect(described_class.date_release(dated.story, on: nil).story.release_on).to be_nil
      expect(described_class.date_release(dated.story, on: day)).to refused(:already_so)
      expect(described_class.date_release(story, on: day)).to refused(:only_releases_have_a_date)
      expect(described_class.date_release(release(state: "accepted"), on: day)).to refused(:accepted_is_frozen)
    end

    it "goes away when undoing what made it a release, even after it got a date" do
      event = Data.define(:id, :kind, :data).new(id: 1, kind: "type_changed", data: { "before" => { "type" => "feature", "estimate" => 3 } })
      lists = Stories::Domain::Lists.new(backlog: [ 142 ])

      undone = described_class.undo(release(release_on: day), event:, last: event, lists:, actor: Actor::OWNER, today:)
      expect(undone.story).to have_attributes(type: "feature", estimate: 3, release_on: nil)
    end

    it "goes away when the release becomes another type" do
      changed = described_class.change_type(release(release_on: day, list: "icebox"), type: "chore")

      expect(changed.story.release_on).to be_nil
    end
  end

  describe "blocked by a story" do
    def block_by(blocking_id, waits: [], **facts) = described_class.block_by(story(**facts), blocking_id:, waits:)
    def reference(project, number) = Stories::Domain::Rules::Reference.new(project:, number:)

    it "gives the story that it waits for" do
      expect(block_by(150)).to eq(150)
    end

    it "refuses a story that waits for itself" do
      expect(block_by(142)).to refused(:blocks_itself)
    end

    it "refuses a story that already waits for it, also through others" do
      expect(block_by(150, waits: [ [ 150, 142 ] ])).to refused(:cycle)
      expect(block_by(150, waits: [ [ 150, 151 ], [ 151, 152 ], [ 152, 142 ] ])).to refused(:cycle)
    end

    it "lets two stories wait for the same one, which is no cycle" do
      expect(block_by(150, waits: [ [ 151, 150 ], [ 151, 142 ], [ 142, 152 ] ])).to eq(150)
    end

    it "has nothing to tell when it already waits for that story" do
      expect(block_by(150, waits: [ [ 142, 150 ] ])).to refused(:already_so)
    end

    it "needs a story that can still move" do
      expect(block_by(150, state: "accepted")).to refused(:accepted_is_done)
      expect(block_by(150, archived: true)).to refused(:archived)
    end

    it "reads a story only from the whole text" do
      expect(described_class.reference(" #14 ")).to eq(reference(nil, 14))
      expect(described_class.reference("knotty #3")).to eq(reference("knotty", 3))
      expect(described_class.reference("Sitio  nuevo\n#3")).to eq(reference("Sitio nuevo", 3))
      expect(described_class.reference("#14 del cliente")).to be_nil
      expect(described_class.reference("Espera a #")).to be_nil
      expect(described_class.reference("#1234567890")).to be_nil
    end
  end

  it "has nothing to tell when the points or the type are the ones it had" do
    expect(described_class.estimate(story, points: 3, actor: Actor::OWNER)).to refused(:already_so)
    expect(described_class.change_type(bug(list: "backlog"), type: "bug")).to refused(:already_so)
    expect(described_class.change_type(story, type: "feature")).to refused(:already_so)
    expect(described_class.change_type(story, type: "feature", points: 5).story.estimate).to eq(5)
  end

  describe "undoing" do
    let(:lists) { Stories::Domain::Lists.new(icebox: [ 150, 139, 151 ], backlog: [ 142, 160 ]) }

    def event(kind, before, place: nil, id: 7)
      Struct.new(:id, :kind, :data).new(id, kind, { "before" => before, "place" => place }.compact)
    end

    def undo(story, event, last: event, actor: Actor::OWNER, today: self.today) = described_class.undo(story, event:, last:, lists:, actor:, today:)

    it "puts back what was there, beside the closest neighbour that is left" do
      started = event("started", { "state" => "unstarted", "list" => "icebox" }, place: { "before" => [ 999, 139, 150 ] })

      expect(undo(story(state: "started"), started)).to have_attributes(
        event: "undone", place: 139, story: have_attributes(state: "unstarted", list: "icebox")
      )
    end

    it "goes to the top when no neighbour is left, and keeps its place when it had not moved" do
      expect(undo(story, event("moved", { "list" => "icebox" }, place: { "before" => [ 999 ] })).place).to eq(:top)
      expect(undo(story(archived: true), event("archived", { "archived" => false }, place: { "before" => [ 160 ] })).place).to eq(160)
      expect(undo(story(estimate: 8), event("estimated", { "estimate" => 3 })).place).to be_nil
    end

    it "reaches only the last change, and no text or note" do
      estimated = event("estimated", { "estimate" => 1 })

      expect(undo(story, estimated, last: event("started", {}, id: 8))).to refused(:nothing_to_undo)
      expect(undo(story, event("edited", {}))).to refused(:nothing_to_undo)
    end

    it "takes back an Accept only during its own iteration" do
      accepted = story(state: "accepted", accepted_on: Date.new(2026, 12, 7))
      before = event("accepted", { "state" => "delivered", "accepted_on" => nil })

      expect(undo(accepted, before, today: Date.new(2026, 12, 13)).story).to have_attributes(state: "delivered", accepted_on: nil)
      expect(undo(accepted, before, today: Date.new(2026, 12, 14))).to refused(:iteration_closed)
    end
  end
end
