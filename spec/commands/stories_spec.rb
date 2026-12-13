require "rails_helper"

RSpec.describe "Commands over stories" do
  let(:now) { BoardHelper::THURSDAY }
  let(:project) { create_project }

  def undo(story, at: now) = UndoChange.call(story.events.last, actor: "owner", now: at)
  def refused(reason) = eq(Stories::Domain::Refusal.new(reason))

  describe "order" do
    before { %w[A B C].each { |title| add_story(project, title) } }

    def story(title) = Story.find_by!(title:)
    def move(title, place, to: "backlog") = MoveStory.call(story(title), to:, place:, actor: "owner", now:)

    it "puts a story at the top, at the end or after another" do
      move("C", :top)
      expect(titles(project, "backlog")).to eq(%w[C A B])
      move("C", story("A").id)
      expect(titles(project, "backlog")).to eq(%w[A C B])
      move("A", :end)
      expect(titles(project, "backlog")).to eq(%w[C B A])
    end

    it "adds from Current at the top, from the Backlog at the end and from the Icebox on top" do
      add_story(project, "D", panel: "current")
      add_story(project, "E", panel: "backlog")
      %w[F G].each { |title| add_story(project, title, panel: "icebox") }

      expect(titles(project, "backlog")).to eq(%w[D A B C E])
      expect(titles(project, "icebox")).to eq(%w[G F])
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
      ArchiveStory.call(story("B"), actor: "owner", now:)
      undo(story("C"))

      expect(titles(project, "backlog")).to eq(%w[A C D])
    end

    it "returns to the Icebox, in its place, when a Start from there is undone" do
      %w[F G H].each { |title| add_story(project, title, panel: "icebox") }
      take(story("G"), "start")
      expect(titles(project, "backlog").first).to eq("G")

      undo(story("G"))
      expect(titles(project, "icebox")).to eq(%w[H G F])
      expect(story("G").state).to eq("unstarted")
    end
  end

  describe "undo" do
    let(:story) { add_story(project) }

    it "puts back each kind of change" do
      changes = [
        -> { ChangeState.call(story, step: "start", actor: "owner", now:) },
        -> { EstimateStory.call(story, points: 8, actor: "owner", now:) },
        -> { ChangeType.call(story, type: "bug", actor: "owner", now:) },
        -> { ArchiveStory.call(story, actor: "owner", now:) }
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
      expect(undo(story, at: Time.zone.local(2026, 12, 13, 23, 55)).kind).to eq("undone")
      expect(story.reload).to have_attributes(state: "delivered", accepted_on: nil)
    end

    it "undoes only the last change, once" do
      take(story, "start", "finish")
      first_step = story.events.find_by!(kind: "started")

      expect(UndoChange.call(first_step, actor: "owner", now:)).to refused(:nothing_to_undo)
      undo(story)
      expect(undo(story)).to refused(:nothing_to_undo)
      expect(UndoChange.call(story.events.find_by!(kind: "finished"), actor: "owner", now:)).to refused(:nothing_to_undo)
    end
  end

  describe "the date of an Accept" do
    it "is the owner's local day, not the one in UTC" do
      story = take(add_story(project), "start", "finish", "deliver")
      travel_to(Time.utc(2026, 12, 14, 3)) { Stories::UseCases::Accept.new.call(story.id, actor: "owner").value! }

      expect(story.reload.accepted_on).to eq(Date.new(2026, 12, 13))
    end
  end

  describe "editing" do
    let(:story) { add_story(project, "Título") }

    def edit(text, was:, field: "description", at: now) = EditStory.call(story, field:, text:, was:, actor: "owner", now: at)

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
      expect(EditStory.call(created, field: "description", text: "c", was: "a\r\nb", actor: "owner", now:)).to have_attributes(description: "c")
    end

    it "overwrites no note that was corrected in another window" do
      WriteNote.call(story, body: "original", actor: "owner", now:)
      note = story.notes.first
      CorrectNote.call(note, body: "de la otra ventana", was: "original", actor: "owner", now:)

      expect(CorrectNote.call(note, body: "mía", was: "original", actor: "owner", now:)).to refused(:changed_elsewhere)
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

    expect(ChangeState.call(stale, step: "finish", actor: "owner", now:)).to refused(:wrong_state)
  end
end
