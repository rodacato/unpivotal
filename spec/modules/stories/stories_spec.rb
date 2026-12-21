require "rails_helper"

RSpec.describe "The use cases of Stories, with the database" do
  let(:now) { BoardHelper::THURSDAY }
  let(:project) { create_project }

  def undo(story, at: now) = run(:Undo, story.events.last.id, now: at)

  describe "order" do
    before { %w[A B C].each { |title| add_story(project, title) } }

    def story(title) = Story.find_by!(title:)
    def move(title, place, to: "backlog") = run(:Move, story(title).id, to:, place:, now:)

    it "puts a story at the top, at the end or after another" do
      move("C", :top)
      expect(titles(project, "backlog")).to eq(%w[C A B])
      move("C", story("A").id)
      expect(titles(project, "backlog")).to eq(%w[A C B])
      move("A", :end)
      expect(titles(project, "backlog")).to eq(%w[C B A])
    end

    it "adds to Current at the top, to the Backlog at the end and to the Icebox on top" do
      add_story(project, "D", panel: "current")
      add_story(project, "E", panel: "backlog")
      %w[F G].each { |title| add_story(project, title, panel: "icebox") }

      expect(titles(project, "backlog")).to eq(%w[A B C E])
      expect(titles(project, "current")).to eq(%w[D])
      expect(titles(project, "icebox")).to eq(%w[G F])
    end

    describe "in Current, by state" do
      # Current from top to bottom: Entregada (delivered), Lista (finished), Empezada (started), Nueva and Otra (unstarted).
      before do
        %w[Otra Nueva Empezada Lista Entregada].each { |title| add_story(project, title, panel: "current") }
        take(story("Empezada"), "start")
        take(story("Lista"), "start", "finish")
        take(story("Entregada"), "start", "finish", "deliver")
      end

      it "starts grouped by state, the most advanced first" do
        expect(titles(project, "current")).to eq(%w[Entregada Lista Empezada Nueva Otra])
      end

      it "takes a delivered story above everything not delivered, and below the others delivered" do
        take(story("Otra"), "start", "finish", "deliver")
        expect(titles(project, "current")).to eq(%w[Entregada Otra Lista Empezada Nueva])
      end

      it "takes a rejected story to the end of those started" do
        take(story("Entregada"), "reject")
        expect(titles(project, "current")).to eq(%w[Lista Empezada Entregada Nueva Otra])
      end

      it "puts back an undone change where the story was" do
        take(story("Nueva"), "start")
        undo(story("Nueva"))
        expect(titles(project, "current")).to eq(%w[Entregada Lista Empezada Nueva Otra])
      end

      it "moves a story only among those of its state" do
        expect(move("Otra", :top, to: "current")).to be_success
        expect(titles(project, "current")).to eq(%w[Entregada Lista Empezada Otra Nueva])
        expect(move("Otra", story("Entregada").id, to: "current")).to refused(:already_there)
      end
    end

    it "writes nothing when the story is already there" do
      before = Event.count
      results = [ move("A", :top), move("B", story("A").id), move("C", :end) ]

      expect(results).to all(refused(:already_there))
      expect(Event.count).to eq(before)
      expect(titles(project, "backlog")).to eq(%w[A B C])
    end

    it "refuses to go after a story that is no longer in that list" do
      move("B", :top, to: "icebox")

      expect(move("A", story("B").id)).to refused(:place_is_gone)
      expect(move("A", story("A").id)).to refused(:place_is_gone)
    end

    it "never goes after a story of another project" do
      stranger = add_story(create_project(name: "Huerto"), "X")

      expect(move("A", stranger.id)).to refused(:place_is_gone)
    end

    it "returns to its place when the move is undone" do
      move("B", :end)
      undo(story("B"))

      expect(titles(project, "backlog")).to eq(%w[A B C])
    end

    it "returns beside its old neighbours when the closest one is gone" do
      add_story(project, "D")
      move("C", :end)
      run(:Archive, story("B").id, now:)
      undo(story("C"))

      expect(titles(project, "backlog")).to eq(%w[A C D])
    end

    it "returns to the Icebox, in its place, when a Start from there is undone" do
      %w[F G H].each { |title| add_story(project, title, panel: "icebox") }
      take(story("G"), "start")
      expect(titles(project, "current")).to eq(%w[G])

      undo(story("G"))
      expect(titles(project, "icebox")).to eq(%w[H G F])
      expect(story("G").state).to eq("unstarted")
    end
  end

  describe "undo" do
    it "archives again since the first day when a Restore is undone" do
      story = add_story(project, "Vieja")
      run(:Archive, story.id, now: now - 3.days)
      restored = run(:Restore, story.id, now:).value!
      run(:Undo, restored.id, now:)

      expect(story.reload.archived_at).to eq(now - 3.days)
    end

    let(:story) { add_story(project) }

    it "puts back each kind of change" do
      changes = [
        -> { run(:Start, story.id, now:) },
        -> { run(:Estimate, story.id, points: 8, now:) },
        -> { run(:ChangeType, story.id, type: "bug", now:) },
        -> { run(:Archive, story.id, now:) }
      ]

      changes.each do |change|
        before = story.reload.facts
        change.call
        expect(story.reload.facts).not_to eq(before)
        undo(story)
        expect(story.reload.facts).to eq(before)
      end
    end

    it "brings back the reason that a Finish had cleared" do
      take(story, "start", "finish", "deliver", "reject", "finish")
      undo(story)

      expect(story.reload).to have_attributes(state: "started", rejection_reason: "Falta el caso vacío.")
    end

    it "takes back an Accept during its iteration, and not after" do
      take(story, "start", "finish", "deliver", "accept")

      expect(undo(story, at: Time.zone.local(2026, 12, 14, 0, 5))).to refused(:iteration_closed)
      expect(undo(story, at: Time.zone.local(2026, 12, 13, 23, 55)).value!.kind).to eq("undone")
      expect(story.reload).to have_attributes(state: "delivered", accepted_on: nil)
    end

    it "undoes only the last change, once" do
      take(story, "start", "finish")
      first_step = story.events.find_by!(kind: "started")

      expect(run(:Undo, first_step.id, now:)).to refused(:nothing_to_undo)
      undo(story)
      expect(undo(story)).to refused(:nothing_to_undo)
      expect(run(:Undo, story.events.find_by!(kind: "finished").id, now:)).to refused(:nothing_to_undo)
    end
  end

  describe "the date of an Accept" do
    it "is the owner's local day, not the one in UTC" do
      story = take(add_story(project), "start", "finish", "deliver")
      travel_to(Time.utc(2026, 12, 14, 3)) { Stories::UseCases::Accept.new.call(story.id, actor: Actor::OWNER).value! }

      expect(story.reload.accepted_on).to eq(Date.new(2026, 12, 13))
    end
  end

  describe "editing" do
    let(:story) { add_story(project, "Título") }

    def edit(text, was:, field: "description", at: now) = run(:EditText, story.id, field:, text:, was:, now: at)

    it "tells the saves of one field within 30 minutes as one event, without the text" do
      edit("uno", was: "")
      edit("uno dos", was: "uno", at: now + 29.minutes)
      edit("uno dos tres", was: "uno dos", at: now + 31.minutes)

      edits = story.events.where(kind: "edited")
      expect(edits.map(&:data)).to eq([ { "field" => "description" } ] * 2)
      expect(story.reload.description).to eq("uno dos tres")
    end

    it "overwrites nothing when the text changed in another window" do
      edit("de la otra ventana", was: "")

      expect(edit("mío", was: "")).to refused(:changed_elsewhere)
      expect(story.reload.description).to eq("de la otra ventana")
    end

    it "keeps a title on one line and never empty" do
      edit(" Otro\n título ", was: "Título", field: "title")

      expect(story.reload.title).to eq("Otro título")
      expect(edit(" ", was: "Otro título", field: "title")).to refused(:title_missing)
    end

    it "can edit a description that was created with the line breaks of a form" do
      created = add_story(project, "Con saltos", description: "a\r\nb")

      expect(created.description).to eq("a\nb")
      run(:EditText, created.id, field: "description", text: "c", was: "a\r\nb", now:).value!
      expect(created.reload.description).to eq("c")
    end

    it "overwrites no note that was corrected in another window" do
      run(:WriteNote, story.id, body: "original", now:)
      note = story.notes.first
      run(:CorrectNote, note.id, body: "de la otra ventana", was: "original", now:)

      expect(run(:CorrectNote, note.id, body: "mía", was: "original", now:)).to refused(:changed_elsewhere)
      expect(note.reload.body).to eq("de la otra ventana")
    end

    it "touches no other field" do
      expect(edit("accepted", was: "unstarted", field: "state")).to refused(:unknown_field)
    end
  end

  it "refuses a step that another window already took" do
    story = add_story(project)
    stale = Story.find(story.id)
    take(story, "start", "finish")

    expect(run(:Finish, stale.id, now:)).to refused(:wrong_state)
  end
end
