require "rails_helper"

RSpec.describe "The door of the agents", type: :request do
  let(:agent) { create_agent }
  let(:token) { token_of(agent) }
  let!(:project) { create_project(repositories: [ "github.com/nube/cafeteria" ]) }

  it "opens to a token, and says who answers and what it can do" do
    answer = ask_mcp("initialize", token:, protocolVersion: "2025-11-25", capabilities: {}, clientInfo: { name: "prueba", version: "1" })

    expect(answer.dig("result", "serverInfo", "name")).to eq("unpivotal")
    expect(answer.dig("result", "instructions")).to include("call context")
    expect(Agents::Server::INSTRUCTIONS.size).to be < 4096
    tools = ask_mcp("tools/list", token:).dig("result", "tools")
    expect(tools.map { |tool| tool["name"] }).to include("context", "search", "read_story")
    expect(tools.map { |tool| tool.dig("inputSchema", "additionalProperties") }).to all(be(false))
  end

  it "tells nothing of the board without a token that is alive" do
    revoked = token_of(agent, computer: "Vieja").tap { agent.tokens.last.revoke }
    off = token_of(create_agent(handle: "codex").tap { |other| other.update!(turned_off_at: Time.current) })

    [ nil, "", "inventado", "unpivotal_#{"a" * 40}", revoked, off, agent.tokens.first&.digest ].each do |text|
      ask_mcp("tools/call", token: text, name: "context", arguments: { project: project.name })

      expect(response).to have_http_status(:unauthorized)
      expect(response.body).to be_empty
    end
  end

  it "is not opened by the session of the owner, nor does a token open a page" do
    create_owner
    log_in
    post "/mcp", params: { jsonrpc: "2.0", id: 1, method: "tools/list" }.to_json, headers: { "Content-Type" => "application/json", "Accept" => "application/json" }
    expect(response).to have_http_status(:unauthorized)

    delete session_path
    get root_path, headers: { "Authorization" => "Bearer #{token}" }
    expect(response).to redirect_to(new_session_path)
  end

  it "stops whoever keeps trying without a token, and not the agents" do
    121.times { ask_mcp("tools/list", token: "inventado") }
    expect(response).to have_http_status(:too_many_requests)

    ask_mcp("tools/list", token:)
    expect(response).to have_http_status(:ok)
  end

  it "refuses a page of another site" do
    ask_mcp("tools/list", token:, headers: { "Origin" => "https://example.com" })

    expect(response).to have_http_status(:forbidden)
  end

  it "keeps no stream open" do
    get "/mcp", headers: { "Authorization" => "Bearer #{token}", "Accept" => "text/event-stream" }

    expect(response).to have_http_status(:method_not_allowed)
  end

  it "remembers when the token was used" do
    travel_to(BoardHelper::THURSDAY) { ask_mcp("tools/list", token:) }

    expect(agent.tokens.first.last_used_at).to eq(BoardHelper::THURSDAY)
  end

  it "keeps the token and the text out of the log, also when something breaks" do
    log = StringIO.new
    allow(Rails).to receive(:logger).and_return(ActiveSupport::Logger.new(log))
    allow(Journal::Queries::NoteAuthors).to receive(:of).and_raise("la nota privada")
    subscriber = ActiveSupport::Notifications.subscribe("process_action.action_controller") { |event| log.puts(event.payload[:params]) }
    story = add_story(project, "Una idea privada")
    broken = ask_mcp("tools/call", token:, name: "read_story", arguments: { project: project.name, story: story.number })
    use("search", token:, text: "la palabra privada", project: project.name)

    expect(broken["error"].to_json).not_to include("la nota privada")
    expect(log.string).to include("mcp: RuntimeError at")
    expect(log.string).not_to include(token)
    expect(log.string).not_to include("privada")
  ensure
    ActiveSupport::Notifications.unsubscribe(subscriber)
  end

  it "writes nothing in the log of a body that Rails could not read" do
    log = Rails.root.join("log/test.log")
    before = log.size
    tool = ->(text) { %({"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"ninguna","arguments":{"text":"SOLO-MÍO #{text}"}}}) }
    [ tool.("caf\xE9"), tool.("\\ud800"), "{ SOLO-MÍO" ].each do |body|
      post "/mcp", params: body, headers: { "Authorization" => "Bearer #{token}", "Content-Type" => "application/json", "Accept" => "application/json, text/event-stream" }
    end
    Rails.logger.flush if Rails.logger.respond_to?(:flush)
    written = log.binread(nil, before)

    expect(written).to include('Started POST "/mcp"')
    expect(written).not_to include("SOLO-M".b)
  end
end
