#!/usr/bin/env ruby
# Annotated walkthrough: how an MCP server's tools become a Groq
# `tools:` argument and how a returned `tool_calls` flows back to the
# right MCP server.
#
# Usage:
#   GROQ_API_KEY=gsk_... bundle exec examples/mcp_chat_with_tools.rb [DIR]
#
# Requires the official filesystem MCP server. One-time install:
#   npm install -g @modelcontextprotocol/server-filesystem

require "bundler/setup"
require "groq_ruby"
require "json"

ROOT = ARGV[0] || Dir.pwd

# 1. Describe each MCP server you want to expose. ServerConfig is purely
#    declarative — nothing is spawned yet. `name` is the prefix the bridge
#    uses to namespace this server's tools (so `read_file` from server
#    `fs` becomes `fs__read_file` to the model).
filesystem = GroqRuby::MCP::ServerConfig.new(
  name: "fs",
  command: "npx",
  args: ["-y", "@modelcontextprotocol/server-filesystem", ROOT]
)

# 2. Build the Bridge. This synchronously: spawns each server's stdio
#    process, runs the MCP `initialize` handshake, asks each server for
#    its tool list, and indexes those tools by namespaced name.
#
#    From this point on, `bridge.tools` returns OpenAI/Groq-shaped tool
#    definitions ready to drop into chat.completions.
bridge = GroqRuby::MCP::Bridge.new([filesystem])
groq = GroqRuby::Client.new

# Inspect what the bridge advertises:
puts("tools advertised to the model:")
bridge.tools.each { |t| puts("  - #{t[:function][:name]}: #{t[:function][:description]}") }
puts

# 3. The conversation. The system prompt nudges the model to use the
#    tools we just enumerated.
messages = [
  {role: "system", content: "You can use filesystem tools to inspect files in #{ROOT}. Prefer tools over speculation."},
  {role: "user", content: "Look at the README in #{ROOT} and summarise it in two sentences."}
]

# 4. Agent loop. Each iteration:
#      a. ask Groq for the next assistant turn, passing bridge.tools
#      b. if Groq returned plain content, print it and stop
#      c. otherwise dispatch every tool_call through the bridge and feed
#         the result back as a `role: tool` message
begin
  loop do
    response = groq.chat.completions.create(
      model: "llama-3.3-70b-versatile",
      messages: messages,
      tools: bridge.tools,
      # `tool_choice: "auto"` is the default — Groq decides whether to
      # answer directly or call a tool. Use "required" to force a tool
      # call, or {type: "function", function: {name: "fs__read_file"}}
      # to demand a specific one.
      tool_choice: "auto"
    )

    message = response.choices.first.message
    tool_calls = message.tool_calls

    if tool_calls.nil? || tool_calls.empty?
      puts("\nassistant: #{message.content}")
      break
    end

    # 5. Add the assistant turn (with its tool_calls) to the history,
    #    then resolve each tool_call against the bridge.
    messages << {role: "assistant", content: message.content, tool_calls: tool_calls}

    tool_calls.each do |call|
      fn = call["function"]
      puts("tool call: #{fn["name"]}(#{fn["arguments"]})")

      # bridge.call accepts either a Hash or the raw JSON string Groq
      # returns in `function.arguments`. It looks up the namespaced name,
      # forwards the call to the owning MCP server, and returns the
      # server's tool_call result (typically `{"content" => [...]}`).
      result = bridge.call(fn["name"], fn["arguments"])

      messages <<
        {
          role: "tool",
          tool_call_id: call["id"],
          # The chat-completions endpoint expects tool results as strings.
          # Most MCP results are wrapped Hashes — encode them so the model
          # sees structured data on the next turn.
          content: JSON.generate(result)
        }
    end
  end

ensure
  # 6. Always stop the bridge. This kills each MCP server's child
  #    process and closes the stdio pipes.
  bridge.stop
end
