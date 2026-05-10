module GroqRuby
  # Model Context Protocol (MCP) client. Lets a Groq agent talk to MCP
  # servers — local processes (stdio transport) that expose tools and
  # resources via JSON-RPC 2.0.
  #
  # Two ways in:
  #
  # 1. Direct {Client} — connect to one server, call tools yourself:
  #
  #        config = GroqRuby::MCP::ServerConfig.new(name: "fs", command: "...", args: [...])
  #        client = GroqRuby::MCP::Client.connect(config)
  #        tools  = client.tools_list
  #        result = client.tools_call(name: "read_file", arguments: {path: "/foo"})
  #        client.stop
  #
  # 2. {Bridge} — wire many servers into Groq's `chat.completions(tools:)`
  #    automatically and route tool_calls back to the owning server.
  #
  #        bridge = GroqRuby::MCP::Bridge.new([fs_config, weather_config])
  #        groq.chat.completions.create(..., tools: bridge.tools)
  #        # then bridge.call(tool_call.function.name, JSON.parse(tool_call.function.arguments))
  module MCP
    PROTOCOL_VERSION = "2024-11-05".freeze
  end
end
