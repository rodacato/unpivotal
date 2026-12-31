require "rails_helper"
require "rake"

RSpec.describe "purge tasks" do
  before(:all) { Rails.application.load_tasks if Rake::Task.tasks.empty? }

  around do |example|
    Dir.mktmpdir { |folder| @folder = folder and example.run }
  end

  before do
    files = Importing::Adapters::TemporaryFiles.new(folder: @folder)
    allow(Importing::Adapters::TemporaryFiles).to receive(:new).and_return(files)
  end

  let(:cafe) { create_project(name: "Cafetería Nube", space: "Freelance") }
  let(:tasks) { create_project(name: "Mis pendientes", space: "Empleo") }

  def full_story(project, title = "Pagar con tarjeta guardada")
    add_story(project, title, description: "El texto del owner").tap do |story|
      run(:WriteNote, story.id, body: "Falta el caso vacío.").value!
      run(:Block, story.id, reason: "Espera los precios").value!
      run(:AddTasks, story.id, text: "Cobrar\nAvisar").value!
      run(:AddLabel, story.id, text: "pagos").value!
      run(:AddLabel, story.id, text: title).value!
      run(:EditText, story.id, field: "description", text: "Resumen", was: story.description, actor: Actor.agent("claude")).value!
      run(:AddImage, story.id, filename: "boceto.png", data: TestImages::PNG).value!
      run(:ChangeEpic, story.id, epic_id: project.epics.find_or_create_by!(name: "Pagos") { |epic| epic.position = 1 }.id).value!
    end
  end

  def type(name)
    allow(IO).to receive(:console).and_return(instance_double(IO, print: nil, gets: "#{name}\n"))
  end

  def purge(what, **named)
    stub_const("ENV", ENV.to_h.except("PROJECT", "STORY", "SPACE").merge(named.to_h { |key, value| [ key.to_s, value.to_s ] }))
    Rake::Task["purge:#{what}"].tap(&:reenable).invoke
  end

  # The counter of numbers stays where it was: the gap that a purge leaves is the only trace, by ADR 0006.
  def everything
    [ Space, Project, ProjectPause, ProjectRepository, ProjectLogo, Epic, Story, Note, Task, Image, Label, StoryLabel, Blocker, Event, ReplacedText ].to_h { |table| [ table, table.order(:id).map { |row| row.attributes.except("next_number") } ] }
  end

  it "deletes a story with all that is its own, and nothing else" do
    kept = full_story(cafe, "La que se queda")
    before = everything
    story = full_story(cafe)
    type("Pagar con tarjeta guardada")

    Importing::Adapters::TemporaryFiles.new.keep("Un tablero a medias")

    expect { purge(:story, PROJECT: "freelance/cafetería nube", STORY: story.number) }.to output(/1 texto anterior\b.*2 tareas.*1 imagen\b.*1 historia\b.*Listo, se borró/m).to_stdout
    expect(Dir.children(@folder)).to be_empty
    expect(everything).to eq(before)
    expect(kept.reload.notes.count).to eq(1)
    expect(kept.tasks.count).to eq(2)
  end

  it "leaves a story that blocks another readable there, ended and without the purged one" do
    waiting, paused = Array.new(2) { |number| add_story(cafe, "Espera #{number}") }
    story = add_story(cafe)
    run(:BlockBy, waiting.id, blocking_id: story.id)
    run(:Unblock, run(:BlockBy, paused.id, blocking_id: story.id).value!.data["blocker_id"])
    run(:BlockBy, paused.id, blocking_id: story.id)
    run(:Archive, story.id)
    type("Pagar con tarjeta guardada")

    expect { purge(:story, PROJECT: "Freelance/Cafetería Nube", STORY: story.number) }.to output(/3 bloqueos de otras historias.*Listo/m).to_stdout
    expect(Blocker.where(story: paused).pluck(:ended_at).uniq.size).to eq(2)
    [ waiting, paused ].each do |left|
      expect(Blocker.where(story: left)).to all(have_attributes(blocking_story_id: nil, reason: "Una historia purgada", ended_at: be_present))
      expect(left.reload.facts.blocked).to be(false)
      history = left.events.map { |event| ApplicationController.helpers.event_text(event) }
      expect(history).to include("Bloqueada: Una historia purgada")
    end
    expect(Blocker.where("reason LIKE ?", "%tarjeta%")).to be_empty
  end

  it "deletes a space with its projects, and leaves the others as they were" do
    full_story(cafe)
    before = everything
    2.times { |number| full_story(tasks, "Pendiente #{number}") }
    run(:Archive, Story.last.id)
    tasks.pauses.create!(paused_on: Date.new(2026, 12, 8))
    tasks.repositories.create!(address: "github.com/empleo/pendientes")
    tasks.put_logo(TestImages::PNG)
    type("Empleo")

    expect { purge(:space, SPACE: "empleo") }.to output(/2 historias.*1 pausa.*1 repositorio.*1 logo.*1 proyecto.*1 espacio/m).to_stdout
    expect(everything).to eq(before)
  end

  it "deletes nothing when the name is not the same" do
    story = full_story(cafe)
    before = everything

    [ "", "pagar", "Freelance" ].each do |name|
      type(name)
      expect { purge(:story, PROJECT: "Freelance/Cafetería Nube", STORY: story.number) }.to raise_error(SystemExit).and output.to_stdout.and output(/No se borró nada/).to_stderr
    end
    expect(everything).to eq(before)
  end

  it "deletes nothing without a terminal, or without saying what" do
    story = full_story(cafe)
    allow(IO).to receive(:console).and_return(nil)

    expect { purge(:story, PROJECT: "Freelance/Cafetería Nube", STORY: story.number) }.to raise_error(SystemExit).and output(/necesita una terminal/).to_stderr
    expect { purge(:story) }.to raise_error(SystemExit).and output(/No hay un proyecto/).to_stderr
    expect { purge(:story, PROJECT: "Freelance/Cafetería Nube", STORY: story.number + 1) }.to raise_error(SystemExit).and output(/No hay una historia/).to_stderr
    expect { purge(:space, SPACE: "") }.to raise_error(SystemExit).and output(/No hay un espacio/).to_stderr
    expect(Story.exists?(story.id)).to be(true)
  end

  it "keeps everything when something stops it halfway" do
    story = full_story(cafe)
    before = everything
    ActiveRecord::Base.connection.execute(<<~SQL)
      CREATE FUNCTION fail_on_purpose() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN RAISE EXCEPTION 'not today'; END $$;
      CREATE TRIGGER fail_on_purpose BEFORE DELETE ON stories FOR EACH ROW EXECUTE FUNCTION fail_on_purpose();
    SQL

    expect { ActiveRecord::Base.transaction(requires_new: true) { Stories::Adapters::Purge.new(story).call } }
      .to raise_error(ActiveRecord::StatementInvalid, /not today/)
    expect(everything).to eq(before)
  end

  it "still undoes a move that was made beside a purged story" do
    first, second, third = %w[Uno Dos Tres].map { |title| add_story(cafe, title) }
    moved = run(:Move, third.id, to: "backlog", place: :top).value!
    Stories::Adapters::Purge.new(second).call

    expect(run(:Undo, moved.id)).to be_success
    expect(titles(cafe, "backlog")).to contain_exactly(first.title, third.title)
  end
end
