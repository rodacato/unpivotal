require "rails_helper"

RSpec.describe "N4: state and history agree" do
  let(:now) { BoardHelper::THURSDAY }
  let(:project) { create_project }
  let!(:story) { add_story(project, "Primera") }
  let!(:other) { add_story(project, "Segunda") }
  let!(:idea) { add_story(project, "Idea", panel: "icebox") }
  let!(:started) { take(add_story(project, "En curso"), "start") }
  let!(:delivered) { take(add_story(project, "Lista"), "start", "finish", "deliver") }
  let!(:archived) { add_story(project, "Vieja").tap { |old| ArchiveStory.call(old, actor: "owner", now:) } }
  let!(:note) { WriteNote.call(story, body: "Primera nota", actor: "owner", now:).story.notes.first }

  def commands
    {
      CreateStory => -> { CreateStory.call(project, title: "Nueva", panel: "icebox", actor: "owner", now:) },
      ChangeState => -> { ChangeState.call(idea, step: "start", actor: "owner", now:) },
      Stories::UseCases::Accept => -> { accept_story(delivered) },
      EstimateStory => -> { EstimateStory.call(story, points: 8, actor: "owner", now:) },
      ChangeType => -> { ChangeType.call(story, type: "bug", actor: "owner", now:) },
      MoveStory => -> { MoveStory.call(other, to: "backlog", place: :top, actor: "owner", now:) },
      ArchiveStory => -> { ArchiveStory.call(story, actor: "owner", now:) },
      RestoreStory => -> { RestoreStory.call(archived, actor: "owner", now:) },
      UndoChange => -> { UndoChange.call(started.events.last, actor: "owner", now:) },
      EditStory => -> { EditStory.call(story, field: "title", text: "Otro", was: "Primera", actor: "owner", now:) },
      WriteNote => -> { WriteNote.call(story, body: "Otra nota", actor: "owner", now:) },
      CorrectNote => -> { CorrectNote.call(note, body: "Corregida", was: "Primera nota", actor: "owner", now:) }
    }
  end

  def everything = [ Story, Note, Event ].map { |table| table.order(:id).map(&:attributes) }

  def break_the_history
    ActiveRecord::Base.connection.execute(<<~SQL)
      CREATE FUNCTION fail_on_purpose() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN RAISE EXCEPTION 'no event today'; END $$;
      CREATE TRIGGER fail_on_purpose BEFORE INSERT ON events FOR EACH ROW EXECUTE FUNCTION fail_on_purpose();
    SQL
  end

  it "covers every command of the app" do
    written = { "app/commands" => "*.rb", "app/modules" => "*/use_cases/*.rb" }.flat_map do |root, files|
      Dir.glob(files, base: Rails.root.join(root)).map { |file| file.delete_suffix(".rb").camelize }
    end

    expect(commands.keys.map(&:name)).to match_array(written - [ "RecordsStories" ])
  end

  it "leaves everything as it was when the event cannot be written" do
    break_the_history
    before = everything

    commands.each do |name, call|
      expect { call.call }.to raise_error(ActiveRecord::StatementInvalid, /no event today/), "#{name} wrote no event"
      expect(everything).to eq(before), "#{name} changed something without its event"
    end
  end

  it "writes exactly one event for each change" do
    commands.each do |name, call|
      expect { call.call }.to change(Event, :count).by(1), "#{name} did not write one event"
    end
  end
end
