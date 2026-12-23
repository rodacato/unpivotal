# Where agents come in. It shares nothing with the pages: no session, no cookie and no form, only a token.
class McpController < ActionController::API
  include InterfaceLanguage
  before_action { @token = AgentToken.opened_by(request.authorization.to_s[/\ABearer (\S+)\z/i, 1]) }
  # Whoever has no token is counted together, so nobody outside can spend what is of an agent.
  rate_limit to: 120, within: 1.minute, by: -> { @token&.id || "unknown" }
  before_action :refuse, unless: -> { @token }

  def answer
    @token.used
    status, headers, body = Agents::Server.answer(rack_request, token: @token)
    response.headers.merge!(headers)
    self.status = status
    self.response_body = body
  end

  private

  def refuse
    response.headers["WWW-Authenticate"] = "Bearer"
    head :unauthorized
  end

  # raw_post is the body from its start, whoever read it before.
  def rack_request
    Rack::Request.new(request.env.merge("rack.input" => StringIO.new(request.raw_post)))
  end
end
