# Speaks to /mcp as an agent does.
module McpHelper
  def create_agent(handle: "claude", name: "Claude", tool: "Claude Code", **rest)
    Agent.create!(handle:, name:, tool:, **rest)
  end

  def token_of(agent, computer: "Laptop", **reach)
    AgentToken.issue(agent, computer:, **reach).text
  end

  def ask_mcp(method, token:, headers: {}, **params)
    post "/mcp", params: { jsonrpc: "2.0", id: 1, method:, params: }.to_json,
                 headers: { "Authorization" => "Bearer #{token}", "Content-Type" => "application/json", "Accept" => "application/json, text/event-stream", **headers }
    response.parsed_body
  end

  # What a tool answers, with the names of its values as symbols.
  def use(tool, token:, **arguments)
    result = ask_mcp("tools/call", token:, name: tool, arguments:).fetch("result")
    @said_an_error = result["isError"]
    text = result.dig("content", 0, "text")
    JSON.parse(text, symbolize_names: true)
  rescue JSON::ParserError
    text
  end

  def said_an_error? = @said_an_error

  # Every part of the answer, as the protocol gives it: an image comes as one part and its text as another.
  def parts_of(tool, token:, **arguments)
    ask_mcp("tools/call", token:, name: tool, arguments:).fetch("result").fetch("content")
  end
end
