require "rails_helper"

RSpec.describe "The numbers of one project, for a panel outside the app", type: :request do
  let(:agent) { create_agent(handle: "panel", name: "Panel") }
  let(:token) { token_of(agent, can: []) }
  let!(:cafe) { create_project(starting_velocity: 8, repositories: [ "github.com/nube/cafeteria" ]) }

  before { travel_to BoardHelper::THURSDAY }

  def numbers(**options) = use("project_numbers", token:, repository: "https://github.com/nube/cafeteria.git", **options)

  it "gives the points of the week as the board says them" do
    take(add_story(cafe, points: 3), "start", "finish", "deliver", "accept")
    take(add_story(cafe, points: 2), "start")

    expect(numbers[:points]).to eq(accepted: 3, open: 2, velocity: 8, room: 3)
    expect(numbers[:iteration]).to eq(number: 1, starts_on: "2026-12-07", ends_on: "2026-12-13")
    create_owner
    log_in
    get project_path(cafe)
    expect(panel_text("Current")).to include("3 aceptados · 2 por terminar · caben 3 más")
  end

  it "leaves no room below zero when Current passes the velocity" do
    2.times { take(add_story(cafe, points: 5), "start") }

    expect(numbers[:points]).to include(open: 10, room: 0)
  end

  it "says since when each delivered story waits, counted from its last delivery" do
    story = take(add_story(cafe), "start", "finish", "deliver", "reject")
    again = BoardHelper::THURSDAY + 2.hours
    take(story, "finish", "deliver", now: again)
    take(add_story(cafe, "Sin entregar"), "start", "finish")

    expect(numbers[:waiting_for_the_owner]).to eq([ { story: story.number, since: again.iso8601 } ])
  end

  it "gives the latest result of a review after the last delivery, and none once it is delivered again" do
    qa = Actor.agent("claude-qa", name: "Claude QA", role: "review")
    morning = BoardHelper::THURSDAY
    story = take(add_story(cafe), "start", "finish", now: morning)
    review = ->(result, minute) { run(:WriteNote, story.id, body: "Revisé main.", review: result, actor: qa, now: morning + minute.minutes).value! }
    review.call("fails", 1)
    take(story, "deliver", now: morning + 2.minutes)
    expect(numbers[:waiting_for_the_owner].first).not_to have_key(:review)

    %w[incomplete fails passes].each.with_index(3) do |result, minute|
      review.call(result, minute)
      expect(numbers[:waiting_for_the_owner].first).to include(review: result)
    end

    take(story, "reject", "finish", "deliver", now: morning + 6.minutes)
    expect(numbers[:waiting_for_the_owner].first).not_to have_key(:review)
  end

  it "gives no velocity of a paused project, and says that it is paused" do
    cafe.pauses.create!(paused_on: Date.new(2026, 12, 8))

    expect(numbers[:points].keys).to eq(%i[accepted open])
    expect(numbers[:project]).to include(paused: true)
  end

  it "gives its mark, and an address that opens its page" do
    expect(numbers[:mark]).to eq(letters: "CN", color: ProjectMark::COLORS[cafe.color])

    url = numbers[:project][:url]
    create_owner
    log_in
    get url
    expect(page.at_css("h1").text).to eq("Cafetería Nube")
  end

  it "gives the address from which its number opens any story, also one that nobody started" do
    stories = [ add_story(cafe, "Pagar con tarjeta"), add_story(cafe, "Pagar en abonos", panel: "icebox"),
                take(add_story(cafe, "Cobrar la propina"), "start", "finish", "deliver", "accept") ]
    url = numbers[:project][:url]
    create_owner
    log_in

    stories.each do |story|
      get "#{url}/stories/#{story.number}"
      expect(response).to have_http_status(:ok)
      expect(page.at_css("title").text).to start_with("Cafetería Nube ##{story.number} ")
    end
  end

  it "gives the image of the logo only when it is asked for" do
    cafe.put_logo(TestImages.png(128))

    expect(numbers[:mark]).to include(logo_version: cafe.logo_version)
    image, about = parts_of("project_numbers", token:, project: "Cafetería Nube", logo: true)
    expect(image).to include("type" => "image", "mimeType" => "image/png", "data" => Base64.strict_encode64(TestImages.png(128)))
    expect(JSON.parse(about["text"])["mark"]).to include("logo_version" => cafe.logo_version)
  end

  it "answers about a project out of its reach as if there were none" do
    cafe
    other = token_of(agent, computer: "Otra", can: [], project: create_project(name: "Huerto"))

    answer = use("project_numbers", token: other, project: "Cafetería Nube")
    expect(answer).to eq(use("project_numbers", token: other, project: "No existe"))
    expect(said_an_error?).to be(true)
  end

  it "is offered to no token that does more than read" do
    [ %w[notes], %w[bugs], %w[work] ].each do |can|
      names = ask_mcp("tools/list", token: token_of(agent, computer: can.join, can:))["result"]["tools"].map { |tool| tool["name"] }
      expect(names).not_to include("project_numbers")
    end
  end
end
