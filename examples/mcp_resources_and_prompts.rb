#!/usr/bin/env ruby
# Demonstrates the full MCP coverage of Bridge:
#   * tools     — surfaced as Groq function tools
#   * resources — surfaced via a synthetic <server>__read_resource tool
#                 (and inventoried in the system prompt so the LLM knows
#                 which URIs exist)
#   * prompts   — surfaced to YOU (the application), not the LLM
#
# Usage:
#   GROQ_API_KEY=gsk_... bundle exec examples/mcp_resources_and_prompts.rb [DIR]
#
# Requires the official filesystem MCP server. One-time install:
#   npm install -g @modelcontextprotocol/server-filesystem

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

# 1. Inspect what each MCP capability gave us.
puts("tools (#{bridge.tools.size}):")
bridge.tools.each { |t| puts("  - #{t[:function][:name]}") }
puts
puts("resources (#{bridge.resources.size}):")
bridge.resources.each { |r| puts("  - #{r[:resource].uri} (#{r[:resource].name})") }
puts
puts("prompts (#{bridge.prompts.size}):")
bridge.prompts.each { |p| puts("  - #{p[:namespaced_name]}: #{p[:prompt].description}") }
puts

# 2. Build a system prompt that catalogues the available resources so
#    the LLM knows which URIs are valid arguments to the synthetic
#    `<server>__read_resource` tool that Bridge injects into bridge.tools.
resource_catalogue = bridge
  .resources
  .map { |r|
    "  - #{r[:resource].uri} — #{r[:resource].name || r[:resource].description}"
  }
  .join("\n")

system_prompt = <<~PROMPT
  You can use these tools to inspect files in #{ROOT}.

  In addition to the named tools, you can call `fs__read_resource(uri)` to
  fetch any of these resources:
  #{resource_catalogue}
PROMPT

messages = [
  {role: "system", content: system_prompt},
  {role: "user", content: "What's in the README?"}
]

# 3. Run the loop. Bridge.call transparently routes both real tool calls
#    and the synthetic `fs__read_resource` calls.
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
      puts("\nassistant: #{message.content}")
      break
    end

    messages << {role: "assistant", content: message.content, tool_calls: tool_calls}
    tool_calls.each do |call|
      fn = call["function"]
      puts("  -> #{fn["name"]}(#{fn["arguments"]})")
      result = bridge.call(fn["name"], fn["arguments"])
      messages << {role: "tool", tool_call_id: call["id"], content: JSON.generate(result)}
    end
  end

ensure
  bridge.stop
end
