# The gem gives its reporter the whole request, which holds notes. The log gets only what failed and where.
MCP.configure do |config|
  config.exception_reporter = lambda do |exception, _request|
    cause = exception.cause || exception
    ours = cause.backtrace.to_a.find { |line| line.start_with?(Rails.root.join("app").to_s) }
    Rails.logger.error("mcp: #{cause.class} at #{ours || "the gem"}")
  end
end
