require "rails_helper"

RSpec.describe "The work of every project that a token reaches", type: :request do
  let(:agent) { create_agent(handle: "panel", name: "Panel") }
  let(:token) { token_of(agent, can: []) }
  let(:cafe) { create_project }
  let(:tasks) { create_project(name: "Mis pendientes", space: "Empleo") }

  def titles = use("my_work", token:)[:stories].map { |story| story[:title] }

  it "gives in one answer the stories in progress of several projects, each with its project" do
    take(add_story(cafe, "Pagar con tarjeta"), "start")
    take(add_story(tasks, "Documentar las altas"), "start", "finish", "deliver")

    expect(use("my_work", token:)[:stories]).to match([
      include(title: "Pagar con tarjeta", state: "started", project: "Cafetería Nube", space: "Freelance"),
      include(title: "Documentar las altas", state: "delivered", project: "Mis pendientes", space: "Empleo")
    ])
  end

  it "gives an address that opens the page of the story" do
    take(add_story(cafe, "Pagar con tarjeta"), "start")
    url = use("my_work", token:)[:stories].first[:url]

    create_owner
    log_in
    get url
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Pagar con tarjeta")
  end

  it "has the finished, the rejected and the blocked ones, and not what has not started" do
    take(add_story(cafe, "Terminada"), "start", "finish")
    take(add_story(cafe, "Rechazada"), "start", "finish", "deliver", "reject")
    run(:Block, add_story(cafe, "Bloqueada").id, reason: "Espera los precios")
    add_story(cafe, "Sin empezar")

    expect(titles).to contain_exactly("Terminada", "Rechazada", "Bloqueada")
  end

  it "leaves out the accepted, the archived, and the projects archived or paused" do
    take(add_story(cafe, "Aceptada"), "start", "finish", "deliver", "accept")
    run(:Archive, take(add_story(cafe, "Archivada"), "start").id)
    take(add_story(tasks, "De un proyecto archivado"), "start")
    tasks.archive
    paused = create_project(name: "Huerto")
    take(add_story(paused, "De un proyecto pausado"), "start")
    paused.pauses.create!(paused_on: Date.new(2026, 12, 9))

    expect(titles).to be_empty
  end

  it "is offered to no token that does more than read, which has to name each project" do
    [ %w[notes], %w[bugs], %w[notes bugs], %w[work] ].each do |can|
      names = ask_mcp("tools/list", token: token_of(agent, computer: can.join(" "), can:))["result"]["tools"].map { |tool| tool["name"] }

      expect(names).to include("context")
      expect(names).not_to include("my_work")
    end
  end
end
