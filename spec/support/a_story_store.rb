# What every adapter of Stories::Ports::Store does. Needs store, project_id, and id: the number of a delivered story.
RSpec.shared_examples "a story store" do
  let(:now) { Time.new(2026, 12, 10, 10) }
  let(:by) { { actor: Actor::OWNER, now: } }
  let(:refusal) { Stories::Domain::Refusal.new(:wrong_state) }

  def edit_of(text, told: true, kept: nil) = Stories::Domain::Texts::Edit.new(text:, told:, kept:)

  def note_of(text, lesson: false, told: true) = Stories::Domain::Texts::Entry.new(text:, lesson:, told:)

  def add(title, panel: "backlog")
    change = Stories::Domain::Rules.create(title:, type: "bug", panel:)
    store.add_story(project_id, change, title:, description: "", **by)
  end

  # Looks without saving, through the same method that saves.
  def look
    seen = nil
    store.change_story(id, **by) { |*now_saved| (seen = now_saved) && refusal }
    seen
  end

  describe "a change" do
    it "starts from the story as it is, and is saved with its event" do
      event = store.change_story(id, **by) { |story| Stories::Domain::Rules.reject(story, reason: "Falta", actor: Actor::OWNER) }

      expect(event).to have_attributes(story_id: id, kind: "rejected", actor: "owner", created_at: now)
      expect(event.data).to include("before" => { "state" => "delivered", "rejection_reason" => nil })
      expect(look.first).to have_attributes(state: "started", rejection_reason: "Falta")
    end

    it "saves nothing when the rule refuses or breaks" do
      expect(store.change_story(id, **by) { refusal }).to eq(refusal)
      expect { store.change_story(id, **by) { raise "broken" } }.to raise_error("broken")
      expect(look.first.state).to eq("delivered")
    end

    it "keeps the order of the three lists" do
      first, last = add("Uno").story_id, add("Dos").story_id
      idea = add("Idea", panel: "icebox").story_id
      expect(look.last).to have_attributes(icebox: [ idea ], current: [ id ], backlog: [ first, last ])

      event = store.change_story(last, **by) { |story, lists| Stories::Domain::Rules.move(story, to: "backlog", place: :top, lists:) }
      expect(look.last.backlog).to eq([ last, first ])
      expect(event.data).to include("place" => { "before" => [ first ], "after" => nil })
    end
  end

  it "finds an event, and the last one of some kinds" do
    started = store.change_story(add("Uno").story_id, **by) { |story| Stories::Domain::Rules.start(story) }

    expect(store.event(started.id)).to eq(started)
    expect(store.last_event(started.story_id, kinds: %w[created started])).to eq(started)
    expect(store.last_event(started.story_id, kinds: %w[finished])).to be_nil
  end

  it "saves a text, and remembers the event that told it" do
    expect(store.edit_text(id, field: "description", **by) { edit_of("uno") }).to eq(edit_of("uno"))
    store.edit_text(id, field: "description", **by, now: now + 60) { edit_of("dos", told: false) }

    seen = nil
    store.edit_text(id, field: "description", **by) { |*saved| (seen = saved) && refusal }
    expect(seen).to match([ "dos", have_attributes(kind: "edited", actor: "owner", created_at: now) ])
  end

  it "keeps the text that an edit replaced, and gives it back to the rule that restores it" do
    store.edit_text(id, field: "description", **by) { edit_of("dos", kept: "uno") }
    replaced = store.last_event(id, kinds: %w[edited])

    seen = nil
    expect(store.restore_text(replaced.id, **by) { |*texts| (seen = texts) && refusal }).to eq(refusal)
    expect(seen).to eq(%w[dos uno])

    restored = store.restore_text(replaced.id, **by) { edit_of("uno", kept: "dos") }
    expect(restored).to have_attributes(story_id: id, kind: "edited", data: include("field" => "description", "restored" => true))
    store.restore_text(restored.id, **by) { |*texts| (seen = texts) && refusal }
    expect(seen).to eq(%w[uno dos])
  end

  it "blocks a story until its last blocker ends" do
    first, second = Array.new(2) { store.block_story(id, **by) { "Espera accesos" }.data.fetch("blocker_id") }
    expect(look.first.blocked).to be(true)

    expect(store.unblock_story(first, **by)).to have_attributes(kind: "unblocked", story_id: id)
    expect(look.first.blocked).to be(true)
    store.unblock_story(second, **by)
    expect(look.first.blocked).to be(false)
    expect(store.unblock_story(second, **by)).to eq(Stories::Domain::Refusal.new(:already_so))
    expect(store.block_story(id, **by) { refusal }).to eq(refusal)
  end

  it "blocks a story by another, and gives the rule every story blocker that has not ended" do
    other = add("Otra").story_id
    waits = nil
    event = store.block_by_story(id, blocking_id: other, **by) { |_, seen| (waits = seen) && other }
    expect(waits).to eq([])
    expect(look.first.blocked).to be(true)

    expect(store.block_by_story(other, blocking_id: id, **by) { |_, seen| (waits = seen) && refusal }).to eq(refusal)
    expect(waits).to eq([ [ id, other ] ])
    store.unblock_story(event.data.fetch("blocker_id"), **by)
    expect(look.first.blocked).to be(false)
  end

  it "keeps who did it as they were that day, and adds nothing of the owner" do
    agent = Actor.agent("claude", name: "Claude", tool: "Claude Code", model: "modelo-inventado")
    event = store.add_note(id, note_of("uno"), actor: agent, now:)

    expect(event.actor).to eq("agent:claude")
    expect(event.data["author"]).to eq("name" => "Claude", "tool" => "Claude Code", "model" => "modelo-inventado")
    expect(Actor.of(event)).to eq(agent)
    expect(store.add_note(id, note_of("dos"), **by).data).not_to have_key("author")
  end

  it "saves a note and its correction" do
    added = store.add_note(id, note_of("uno"), **by)
    note_id = added.data.fetch("note_id")

    expect(store.change_note(note_id, **by) { note_of("dos", lesson: true) }.kind).to eq("note_corrected")
    expect(store.change_note(note_id, **by) { |body| note_of(body, told: false) }).to be_nil
    expect(store.change_note(note_id, **by) { |*saved| Stories::Domain::Refusal.new(saved) }).to eq(Stories::Domain::Refusal.new([ "dos", true ]))
  end

  describe "labels" do
    it "gives a story a label once, and tells it" do
      expect(store.add_label(id, "pagos", **by)).to have_attributes(story_id: id, kind: "label_added", data: include("name" => "pagos"))
      expect(store.add_label(id, "pagos", **by)).to be_nil
    end

    it "takes a label away once, and tells it" do
      store.add_label(id, "pagos", **by)

      expect(store.remove_label(id, "pagos", **by)).to have_attributes(story_id: id, kind: "label_removed", data: include("name" => "pagos"))
      expect(store.remove_label(id, "pagos", **by)).to be_nil
    end

    it "touches no label of an archived story" do
      store.add_label(id, "pagos", **by)
      store.change_story(id, **by) { |story| Stories::Domain::Rules.archive(story) }
      archived = Stories::Domain::Refusal.new(:archived)

      expect(store.add_label(id, "cobros", **by)).to eq(archived)
      expect(store.remove_label(id, "pagos", **by)).to eq(archived)
    end
  end

  describe "tasks" do
    def item(body, done: false) = Stories::Domain::Tasks::Item.new(body:, done:)

    def add_tasks(*items) = store.add_tasks(id, items, **by).data.fetch("task_ids")

    # Looks at a task without saving, through the same method that saves.
    def look_at(task)
      seen = nil
      store.change_task(task, **by) { |saved| (seen = saved) && refusal }
      seen
    end

    it "adds the tasks of a list with one event, each as it came" do
      event = store.add_tasks(id, [ item("Uno"), item("Dos", done: true) ], **by)

      expect(event).to have_attributes(story_id: id, kind: "tasks_added", actor: "owner", created_at: now)
      expect(event.data.fetch("task_ids").map { |task| look_at(task) }).to eq([ item("Uno"), item("Dos", done: true) ])
    end

    it "saves a change of a task with its event, and nothing when there is nothing to tell" do
      task = add_tasks(item("Uno")).first
      check = ->(saved) { Stories::Domain::Tasks.check(saved, done: true) }

      expect(store.change_task(task, **by, &check)).to have_attributes(story_id: id, kind: "task_done", data: include("task_id" => task))
      expect(look_at(task)).to eq(item("Uno", done: true))
      expect(store.change_task(task, **by, &check)).to be_nil
      expect(store.change_task(task, **by) { refusal }).to eq(refusal)
    end

    it "counts the tasks of the story that are not done" do
      other = add("Otra").story_id
      store.add_tasks(other, [ item("Ajena") ], **by)
      task = add_tasks(item("Uno"), item("Dos", done: true), item("Tres")).first
      store.change_task(task, **by) { |saved| Stories::Domain::Tasks.check(saved, done: true) }

      expect(store.open_tasks(id)).to eq(1)
    end

    it "removes a task, and keeps its text in the event" do
      task = add_tasks(item("Uno")).first

      expect(store.remove_task(task, **by)).to have_attributes(story_id: id, kind: "task_removed", data: include("task_id" => task, "body" => "Uno"))
    end

    it "refuses to change or remove a task that is gone, without asking the rule" do
      task = add_tasks(item("Uno")).first
      store.remove_task(task, **by)
      gone = Stories::Domain::Refusal.new(:task_gone)

      expect(store.change_task(task, **by) { raise "asked the rule" }).to eq(gone)
      expect(store.remove_task(task, **by)).to eq(gone)
    end

    it "touches no task of an archived story" do
      task = add_tasks(item("Uno")).first
      store.change_story(id, **by) { |story| Stories::Domain::Rules.archive(story) }
      archived = Stories::Domain::Refusal.new(:archived)

      expect(store.add_tasks(id, [ item("Dos") ], **by)).to eq(archived)
      expect(store.change_task(task, **by) { raise "asked the rule" }).to eq(archived)
      expect(store.remove_task(task, **by)).to eq(archived)
    end
  end
end
