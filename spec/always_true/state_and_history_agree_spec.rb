require "rails_helper"

RSpec.describe "N4: state and history agree" do
  let(:now) { BoardHelper::THURSDAY }
  let(:project) { create_project }
  let!(:neighbour) { create_project(name: "Vecino") }
  let!(:story) { add_story(project, "Primera") }
  let!(:other) { add_story(project, "Segunda") }
  let!(:idea) { add_story(project, "Idea", panel: "icebox") }
  let!(:started) { take(add_story(project, "En curso"), "start") }
  let!(:finished) { take(add_story(project, "Terminada"), "start", "finish") }
  let!(:delivered) { take(add_story(project, "Lista"), "start", "finish", "deliver") }
  let!(:incomplete) { take(add_story(project, "Incompleta"), "start", "finish", "deliver") }
  let!(:release) { add_story(project, "Abrir a clientes", type: "release", points: nil) }
  let!(:archived) { add_story(project, "Vieja").tap { |old| run(:Archive, old.id, now:) } }
  let!(:note) { run(:WriteNote, story.id, body: "Primera nota", now:).value!.story.notes.first }

  let!(:blocker) { run(:Block, other.id, reason: "Espera accesos", now:).value!.then { |event| Blocker.find(event.data["blocker_id"]) } }
  let!(:task) { run(:AddTasks, other.id, text: "Primera tarea", now:).value!.then { |event| Task.find(event.data["task_ids"].first) } }
  let!(:label) { run(:AddLabel, other.id, text: "pagos", now:) }
  let!(:epic) { project.epics.create!(name: "Pagos", position: 1) }
  let!(:image) { run(:AddImage, other.id, filename: "boceto.png", data: TestImages::PNG, now:).value!.then { |event| Image.find(event.data["image_id"]) } }

  let!(:replaced) do
    run(:EditText, finished.id, field: "title", text: "De un agente", was: "Terminada", actor: Actor.agent("claude"), now:)
    finished.events.last
  end

  def use_cases
    {
      Create: -> { run(:Create, project.id, title: "Nueva", panel: "icebox", now:) },
      Start: -> { run(:Start, idea.id, now:) },
      Finish: -> { run(:Finish, started.id, now:) },
      Deliver: -> { run(:Deliver, finished.id, now:) },
      Accept: -> { run(:Accept, delivered.id, now:) },
      Reject: -> { run(:Reject, incomplete.id, reason: "Falta", now:) },
      Estimate: -> { run(:Estimate, story.id, points: 8, now:) },
      ChangeType: -> { run(:ChangeType, story.id, type: "bug", now:) },
      Move: -> { run(:Move, other.id, to: "backlog", place: :top, now:) },
      ChangeProject: -> { run(:ChangeProject, other.id, project_id: neighbour.id, now:) },
      ChangeEpic: -> { run(:ChangeEpic, story.id, epic_id: epic.id, now:) },
      Archive: -> { run(:Archive, story.id, now:) },
      Restore: -> { run(:Restore, archived.id, now:) },
      Undo: -> { run(:Undo, started.events.last.id, now:) },
      EditText: -> { run(:EditText, story.id, field: "title", text: "Otro", was: "Primera", now:) },
      RestoreText: -> { run(:RestoreText, replaced.id, now:) },
      WriteNote: -> { run(:WriteNote, story.id, body: "Otra nota", now:) },
      Block: -> { run(:Block, started.id, reason: "Espera respuesta", now:) },
      BlockBy: -> { run(:BlockBy, started.id, blocking_id: story.id, now:) },
      DateRelease: -> { run(:DateRelease, release.id, on: Date.new(2026, 12, 20), now:) },
      LinkPullRequest: -> { run(:LinkPullRequest, other.id, url: "https://github.com/nube/cafeteria/pull/#{Event.count}", now:) },
      Unblock: -> { run(:Unblock, blocker.id, now:) },
      CorrectNote: -> { run(:CorrectNote, note.id, body: "Corregida", was: "Primera nota", now:) },
      AddTasks: -> { run(:AddTasks, started.id, text: "- Una\n- [x] Otra", now:) },
      CheckTask: -> { run(:CheckTask, task.id, done: true, now:) },
      CorrectTask: -> { run(:CorrectTask, task.id, body: "Corregida", was: "Primera tarea", now:) },
      RemoveTask: -> { run(:RemoveTask, task.id, now:) },
      AddImage: -> { run(:AddImage, started.id, filename: "boceto.png", data: TestImages::PNG, now:) },
      RemoveImage: -> { run(:RemoveImage, image.id, now:) },
      AddLabel: -> { run(:AddLabel, idea.id, text: "Necesita diseño", now:) },
      RemoveLabel: -> { run(:RemoveLabel, other.id, text: "pagos", now:) }
    }
  end

  def everything = [ Epic, Story, StoryAlias, Note, Task, Image, Label, StoryLabel, Blocker, Event, ReplacedText ].map { |table| table.order(:id).map(&:attributes) }

  def break_the_history
    ActiveRecord::Base.connection.execute(<<~SQL)
      CREATE FUNCTION fail_on_purpose() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN RAISE EXCEPTION 'no event today'; END $$;
      CREATE TRIGGER fail_on_purpose BEFORE INSERT ON events FOR EACH ROW EXECUTE FUNCTION fail_on_purpose();
    SQL
  end

  it "covers every use case" do
    written = Rails.root.glob("app/modules/stories/use_cases/*.rb").map { |file| file.basename(".rb").to_s.camelize.to_sym }

    expect(use_cases.keys).to match_array(written - [ :UseCase ])
  end

  it "leaves everything as it was when the event cannot be written" do
    break_the_history
    before = everything

    use_cases.each do |name, call|
      expect { call.call }.to raise_error(ActiveRecord::StatementInvalid, /no event today/), "#{name} wrote no event"
      expect(everything).to eq(before), "#{name} changed something without its event"
    end
  end

  it "writes exactly one event for each change" do
    use_cases.each do |name, call|
      expect { call.call }.to change(Event, :count).by(1), "#{name} did not write one event"
    end
  end
end
