require "rails_helper"

RSpec.describe "The review of a story in Delivered, in its row", type: :request do
  let(:cafe) { create_project(starting_velocity: 8) }
  let(:qa) { Actor.agent("claude-qa", name: "Claude QA", tool: "Claude Code", role: "review") }
  let(:morning) { BoardHelper::THURSDAY - 4.hours }

  before do
    create_owner
    travel_to BoardHelper::THURSDAY
    log_in
  end

  def review(story, result, now:)
    run(:WriteNote, story.id, body: "Revisé main.", review: result, actor: qa, now:).value!
  end

  def said(story) = row(story).at_css(".row-review")&.text&.squish

  it "shows the result given after the delivery, and leads to its note" do
    story = take(add_story(cafe, "Pagar con tarjeta"), "start", "finish", "deliver", now: morning)
    review(story, "passes", now: morning + 1.hour)
    get project_path(cafe)

    expect(said(story)).to eq("✅ Revisión: cumple")
    expect(row(story).at_css(".row-review")["href"]).to end_with("#note-#{story.notes.maximum(:id)}")
  end

  it "shows the latest result when there are several" do
    story = take(add_story(cafe, "Pagar con tarjeta"), "start", "finish", "deliver", now: morning)
    review(story, "incomplete", now: morning + 1.hour)
    review(story, "fails", now: morning + 2.hours)
    get project_path(cafe)

    expect(said(story)).to eq("❌ Revisión: no cumple")
  end

  it "shows nothing without a review, or with one from before the last delivery" do
    unreviewed = take(add_story(cafe, "Repetir el último pedido"), "start", "finish", "deliver", now: morning)
    returned = take(add_story(cafe, "Pagar con tarjeta"), "start", "finish", "deliver", now: morning)
    review(returned, "passes", now: morning + 1.hour)
    take(returned, "reject", now: morning + 2.hours)
    take(returned, "finish", "deliver", now: morning + 3.hours)
    get project_path(cafe)

    expect([ said(unreviewed), said(returned) ]).to eq([ nil, nil ])
  end

  it "shows nothing in a story that left Delivered, though its note has a result" do
    story = take(add_story(cafe, "Pagar con tarjeta"), "start", "finish", "deliver", now: morning)
    review(story, "passes", now: morning + 1.hour)
    take(story, "reject", now: morning + 2.hours)
    get project_path(cafe)

    expect(said(story)).to be_nil
  end

  it "shows it too where the owner decides, in My work" do
    story = take(add_story(cafe, "Pagar con tarjeta"), "start", "finish", "deliver", now: morning)
    review(story, "passes", now: morning + 1.hour)
    get root_path

    expect(page.at_css("section[aria-label='Te toca decidir']").text.squish).to include("Pagar con tarjeta Espera 4 h ✅ Revisión: cumple")
  end
end
