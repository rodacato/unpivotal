require "rails_helper"

RSpec.describe "The team of agents", type: :request do
  before do
    create_owner
    log_in
  end

  let(:claude) { Agent.create!(handle: "claude", name: "Claude", tool: "Claude Code") }

  def add(**fields)
    get settings_path
    submit(page.at_css(".team-new form"), { agent: { handle: "claude", name: "Claude", tool: "Claude Code", role: "" }.merge(fields) })
  end

  # The form always sends the list of boxes, with an empty value first, as the page does.
  def create_token(agent, computer:, reach: "", can: %w[work])
    get agent_path(agent)
    submit(page.at_css(".space-new"), { computer:, reach:, can: [ "", *can ] })
    page.at_css("#token-text")&.[]("value")
  end

  def main = page.at_css("main").text.squish

  it "adds an agent with its role, and says in the settings that it cannot enter yet" do
    add(handle: " Claude-Revisor ", name: "Claude", role: "review")

    expect(Agent.last).to have_attributes(handle: "claude-revisor", name: "Claude", tool: "Claude Code", role: "review")
    expect(request.path).to eq(agent_path(Agent.last))
    get settings_path
    expect(main).to include("Claude Claude Code · Revisión · sin token")
  end

  it "refuses a handle that is taken or is not one, and keeps what was written" do
    claude
    add(name: "Otro")
    expect(page.at_css(".team-new[open] [role=alert]").text).to include("El identificador ya existe.")
    expect(page.at_css("#agent_name")["value"]).to eq("Otro")

    add(handle: "claude de casa")
    expect(main).to include("El identificador solo lleva minúsculas, números y guiones.")
    expect(Agent.count).to eq(1)
  end

  it "changes its name and role, and never its handle" do
    get agent_path(claude)
    submit(page.at_css("form[action='#{agent_path(claude)}']"), { _method: "patch", agent: { name: "Claudio", role: "implementation", handle: "otro" } })

    expect(claude.reload).to have_attributes(handle: "claude", name: "Claudio", role: "implementation")
    expect { claude.update!(handle: "otro") }.to raise_error(ActiveRecord::ReadonlyAttributeError)
  end

  it "shows a token once, and keeps only its digest" do
    text = create_token(claude, computer: "Laptop")

    expect(text).to match(/\Aunpivotal_\w{40}\z/)
    expect(response.headers["Cache-Control"]).to eq("no-store")
    expect(AgentToken.opened_by(text)).to eq(claude.tokens.first)
    expect(claude.tokens.first.attributes.values.join(" ")).not_to include(text)
    get agent_path(claude)
    expect(response.body).not_to include(text)
    expect(main).to include("Laptop todo el tablero sin usar")
  end

  it "lets a token open only one project, and says so where tokens are listed" do
    cafe = create_project
    create_project(name: "Mis pendientes", space: "Empleo")
    text = create_token(claude, computer: "Contenedor", reach: "project-#{cafe.id}")

    expect(main).to include("abre proyecto Freelance / Cafetería Nube")
    expect(AgentToken.opened_by(text).projects).to eq([ cafe ])
    get agent_path(claude)
    expect(page.at_css(".space-row").text.squish).to include("Contenedor proyecto Freelance / Cafetería Nube")
    expect(page.css("#new-token-reach option").map(&:text)).to eq([ "Todo el tablero", "Empleo", "Freelance", "Empleo / Mis pendientes", "Freelance / Cafetería Nube" ])
  end

  it "keeps what a refused token was to open, and refuses a scope that it cannot read" do
    cafe = create_project
    create_token(claude, computer: "Laptop")
    expect(create_token(claude, computer: "laptop", reach: "project-#{cafe.id}")).to be_nil
    expect(page.at_css("#new-token-reach option[selected]")["value"]).to eq("project-#{cafe.id}")

    [ "proyecto-#{cafe.id}", "project-", nil ].each do |reach|
      post agent_tokens_path(claude), params: { computer: "Otra", reach:, can: [ "", "work" ] }.compact
      expect(response).to have_http_status(:bad_request)
    end
    expect(claude.tokens.count).to eq(1)
  end

  it "lets a token leave notes and report bugs, says so where tokens are listed, and never changes it" do
    cafe = create_project
    text = create_token(claude, computer: "Laptop", reach: "project-#{cafe.id}", can: %w[notes bugs])

    expect(AgentToken.opened_by(text)).to have_attributes(can: %w[notes bugs], only_notes: true)
    get agent_path(claude)
    expect(page.at_css(".space-row").text.squish).to include("Laptop proyecto Freelance / Cafetería Nube, solo para leer, dejar notas y reportar bugs")
    expect { claude.tokens.first.update!(can: %w[work]) }.to raise_error(ActiveRecord::ReadonlyAttributeError)
  end

  it "lets a token without boxes only read, and one that works stories do everything" do
    reader = AgentToken.opened_by(create_token(claude, computer: "Laptop", can: []))
    worker = AgentToken.opened_by(create_token(claude, computer: "Mac"))

    expect([ reader.can, reader.only_notes ]).to eq([ [], true ])
    expect([ worker.can, worker.only_notes ]).to eq([ %w[work], false ])
    expect(page.css(".space-row").map { |row| row.text.squish }).to include(a_string_including("Laptop todo el tablero, solo para leer"))
  end

  it "refuses a token that does not send its boxes or sends one it does not know, and keeps what a refused one was to do" do
    [ nil, "work", [ "", "everything" ] ].each do |can|
      post agent_tokens_path(claude), params: { computer: "Laptop", reach: "", can: }.compact
      expect(response).to have_http_status(:bad_request)
    end
    expect(claude.tokens.count).to eq(0)

    create_token(claude, computer: "Laptop")
    create_token(claude, computer: "Laptop", can: %w[notes])
    expect(page.css(".token-can input[checked]").map { it["value"] }).to eq(%w[notes])
  end

  it "says how to connect an agent with its own variable and the address of this installation, and never with its token" do
    text = create_token(Agent.create!(handle: "claude-qa", name: "Claude QA", tool: "Claude Code"), computer: "Laptop")
    guide = page.at_css(".guide")

    expect(guide.css(".command").map(&:text)).to include(
      "printf 'Pega el token y da Enter: '; read -rs UNPIVOTAL_TOKEN_CLAUDE_QA; echo",
      "claude mcp add --transport http --scope user unpivotal http://www.example.com/mcp --header 'Authorization: Bearer ${UNPIVOTAL_TOKEN}'",
      'UNPIVOTAL_TOKEN="$UNPIVOTAL_TOKEN_CLAUDE_QA" claude'
    )
    expect(guide.css("textarea").map { |field| field.text.delete_prefix("\n") }).to eq(guide.css(".command").map(&:text))
    expect(guide.to_s).not_to include(text)
    expect(guide.text.squish).to include("Debe contestar claude-qa.")
  end

  it "gives the commands of the tool of the agent, or of every one that it knows" do
    commands = ->(tool) { get agent_path(claude.tap { |agent| agent.update!(tool:) }); page.css(".guide .command").map(&:text).grep(/mcp add/).map { |text| text[/\w+/] } }

    expect(commands.("Codex CLI")).to eq(%w[codex])
    expect(commands.("Claude Code")).to eq(%w[claude])
    expect(commands.("agy")).to eq(%w[claude codex])
  end

  it "opens the steps to connect until a token is used, and keeps them at hand after that" do
    get agent_path(claude)
    expect(page.at_css(".guide-part[open] summary").text).to eq("Conectarlo")

    text = create_token(claude, computer: "Laptop")
    AgentToken.opened_by(text).used
    get agent_path(claude)
    expect(page.css(".guide-part[open]")).to be_empty
    expect(page.css(".guide-part summary").map(&:text)).to eq([ "Conectarlo", "Dos agentes en una historia", "Ideas para empezar" ])
  end

  it "opens the steps to connect beside a new token, even when another computer already uses one" do
    AgentToken.opened_by(create_token(claude, computer: "Laptop")).used
    create_token(claude, computer: "Escritorio")

    expect(page.at_css(".guide-part[open] summary")&.text).to eq("Conectarlo")
  end

  it "gives one token to each computer, and revoking it leaves the others" do
    laptop = create_token(claude, computer: "Laptop")
    desktop = create_token(claude, computer: "Escritorio")
    expect(create_token(claude, computer: "LAPTOP")).to be_nil
    expect(main).to include("Esa computadora ya tiene un token. Revócalo primero.")

    get agent_path(claude)
    press("Revocar el token de Laptop")
    expect(AgentToken.opened_by(laptop)).to be_nil
    expect(AgentToken.opened_by(desktop)).to be_present
    expect(create_token(claude, computer: "Laptop")).to be_present
  end

  it "keeps an agent that is off outside, and lets it back in" do
    text = create_token(claude, computer: "Laptop")
    get agent_path(claude)
    press("Apagar agente")

    expect(AgentToken.opened_by(text)).to be_nil
    expect(main).to include("Apagado.")
    expect(page.at_css("#new-token")).to be_nil
    press("Encender agente")
    expect(AgentToken.opened_by(text)).to be_present
  end

  it "is closed to whoever has not logged in" do
    get agent_path(claude)
    delete session_path
    [ -> { get agent_path(claude) }, -> { post agent_tokens_path(claude), params: { computer: "Laptop" } } ].each do |attempt|
      attempt.call
      expect(response).to redirect_to(new_session_path)
    end
    expect(AgentToken.count).to eq(0)
  end
end
