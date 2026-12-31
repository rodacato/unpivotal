require "rails_helper"

RSpec.describe "Undoing a step from the open story", type: :request do
  let(:project) { create_project(starting_velocity: 8) }
  let(:story) { add_story(project) }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def undo_buttons = page.css("button").map { it["aria-label"].to_s }.grep(/\ADeshacer/)

  it "takes back a Deliver on the board, once its notice is gone" do
    take(story, "start", "finish", "deliver")
    get project_path(project, open: story.id)
    press("Deshacer Deliver ##{story.number}")

    expect(story.reload.state).to eq("finished")
    expect(undo_buttons).to be_empty
  end

  it "takes back an Accept on the page of the story" do
    take(story, "start", "finish", "deliver", "accept")
    get page_of(story)
    press("Deshacer Accept ##{story.number}")

    expect(story.reload).to have_attributes(state: "delivered", accepted_on: nil)
  end

  it "keeps the Accept of a closed week and says why" do
    take(story, "start", "finish", "deliver", "accept", now: BoardHelper::THURSDAY - 7.days)
    get page_of(story)

    expect(undo_buttons).to be_empty
    expect(page.at_css(".accept-closed").text).to eq("Su semana ya cerró, así que el Accept se queda.")
  end

  it "calls Finish what accepted a chore" do
    chore = take(add_story(project, "Actualizar la pasarela", type: "chore", points: nil), "start", "finish")
    get page_of(chore)

    expect(undo_buttons).to eq([ "Deshacer Finish ##{chore.number}" ])
  end

  it "calls Finish what an agent did to a chore, and Accept what the owner did after it" do
    chore = take(add_story(project, "Actualizar la pasarela", type: "chore", points: nil), "start")
    run(:Finish, chore.id, actor: Actor.agent("claude", name: "Claude")).value!
    get page_of(chore)
    expect(undo_buttons).to eq([ "Deshacer Finish ##{chore.number}" ])

    run(:Accept, chore.id).value!
    get page_of(chore)
    expect(undo_buttons).to eq([ "Deshacer Accept ##{chore.number}" ])
  end

  it "offers no step to undo when something else changed after it" do
    take(story, "start")
    run(:Estimate, story.id, points: 5)
    get page_of(story)

    expect(undo_buttons).to be_empty
  end
end
