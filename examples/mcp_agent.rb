#!/usr/bin/env ruby
# Minimal MCP-powered agent loop:
#   1. Connect to one or more MCP servers via stdio
#   2. Expose their tools through chat.completions(tools:)
#   3. If the model wants to call a tool, dispatch through the bridge
#      and feed the result back as a follow-up message.
#
# Usage:
#   GROQ_API_KEY=gsk_... bundle exec examples/mcp_agent.rb
#
# This example uses the official @modelcontextprotocol/server-filesystem
# MCP server. Install once with:  npm install -g @modelcontextprotocol/server-filesystem

require "bundler/setup"
require "groq_ruby"
require "json"

ROOT = ARGV[0] || Dir.pwd

filesystem = GroqRuby::MCP::ServerConfig.new(
  name: "fs",
  command: "npx",
  args: ["-y", "@modelcontextprotocol/server-filesystem", ROOT]
)

bridge = GroqRuby::MCP::Bridge.new([filesystem])
groq = GroqRuby::Client.new

messages = [
  {role: "system", content: "You can read files in #{ROOT}. Use tools to answer."},
  {role: "user", content: "List the files in the directory and tell me what's there."}
]

begin
  loop do
    response = groq.chat.completions.create(
      model: "llama-3.3-70b-versatile",
      messages: messages,
      tools: bridge.tools
    )

    message = response.choices.first.message
    tool_calls = message.tool_calls

    if tool_calls.nil? || tool_calls.empty?
      puts(message.content)
      break
    end

    messages << {role: "assistant", content: message.content, tool_calls: tool_calls}
    tool_calls.each do |call|
      function = call["function"]
      result = bridge.call(function["name"], function["arguments"])
      messages <<
        {
          role: "tool",
          tool_call_id: call["id"],
          content: JSON.generate(result)
        }
    end
  end

ensure
  bridge.stop
end
