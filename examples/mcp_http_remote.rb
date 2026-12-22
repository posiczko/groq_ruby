#!/usr/bin/env ruby
# Talk to a remote MCP server over HTTP Streamable transport (no stdio,
# no child process, no `npx`). The server is reached at a single HTTPS
# endpoint and may speak the 2025-11-25 MCP protocol.
#
# Usage:
#   GROQ_API_KEY=gsk_... \
#   SF_TOKEN=...         \
#   bundle exec examples/mcp_http_remote.rb
#
# By default this connects to the Spectrum Ferret staging MCP server.
# Override with MCP_URL=https://your-server/mcp.

require "bundler/setup"
require "groq_ruby"
require "json"

url = ENV.fetch("MCP_URL", "https://mcp-staging.spectrumferret.com/mcp")
token = ENV["SF_TOKEN"]

headers = {}
headers["Authorization"] = "Bearer #{token}" if token

config = GroqRuby::MCP::HttpServerConfig.new(
  name: "remote",
  url: url,
  headers: headers
)

# By default Client.connect picks Protocol::V2025_11_25 for HTTP configs.
# Pass protocol: explicitly if you want to pin a specific version, e.g.
#   GroqRuby::MCP::Client.connect(config, protocol: GroqRuby::MCP::Protocol::V2024_11_05.new)
mcp = GroqRuby::MCP::Client.connect(config)

begin
  puts("Connected to: #{mcp.server_name} #{mcp.server_version}")
  puts("Protocol:     #{mcp.protocol.version}")
  puts("Capabilities: #{mcp.server_capabilities.keys.join(", ")}")
  puts

  tools = mcp.tools_list
  puts("Tools (#{tools.size}):")
  tools.first(10).each { |t| puts("  - #{t.name}: #{t.description}") }
  puts("  ...") if tools.size > 10
ensure
  mcp.stop
end
