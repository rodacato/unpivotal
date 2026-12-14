require "rails_helper"

RSpec.describe Journal::Queries::WhereILeftOff do
  let(:thursday) { BoardHelper::THURSDAY }
  let(:project) { create_project }
  let(:story) { add_story(project, "Repetir el último pedido") }
  let(:other) { add_story(project, "Pagar con tarjeta") }

  def left_off(**where) = described_class.call(**where)&.story

  it "is the story in progress with the latest progress, and its latest note" do
    take(story, "start", now: thursday)
    take(other, "start", now: thursday + 1.hour)
    expect(left_off).to eq(other)

    run(:WriteNote, story.id, body: "Falta el caso de un producto agotado.", now: thursday + 2.hours)
    expect(described_class.call).to have_attributes(story:, at: thursday + 2.hours, note: have_attributes(body: /agotado/))
  end

  it "does not move when a story is estimated, edited or ordered" do
    take(story, "start", now: thursday)
    take(other, "start", now: thursday - 1.hour)
    run(:Estimate, other.id, points: 8, now: thursday + 1.hour)
    run(:EditText, other.id, field: "description", text: "Otro", was: "", now: thursday + 2.hours)

    expect(left_off).to eq(story)
  end

  it "does not count a step that was undone" do
    take(story, "start", now: thursday)
    take(other, "start", now: thursday + 1.hour)
    finished = run(:Finish, story.id, now: thursday + 2.hours).value!
    run(:Undo, finished.id, now: thursday + 3.hours)

    expect(left_off).to eq(other)
  end

  it "leaves out what is delivered, archived or was brought by an import" do
    take(story, "start", "finish", "deliver")
    run(:Archive, take(other, "start").id)
    run(:Start, add_story(project, "Importada").id, actor: Actor::IMPORT)

    expect(left_off).to be_nil
  end

  it "can look in some projects only" do
    take(story, "start", now: thursday)
    garden = create_project(name: "Huerto", space: "Personal")
    watering = take(add_story(garden, "Regar"), "start", now: thursday + 1.hour)

    expect(left_off).to eq(watering)
    expect(left_off(project_id: project.id)).to eq(story)
    expect(left_off(project_id: [ project.id ])).to eq(story)
  end
end
