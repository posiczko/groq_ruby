require "test_helper"
require "support/fake_mcp_transport"

class TestMcpBridge < Minitest::Test
  # The Bridge spawns real Clients via stdio. Rather than spinning up a
  # real subprocess, we construct it from FakeMcpTransport-backed Clients
  # via the same private indexing the real constructor uses.
  def setup
    @fs_transport = build_transport(
      server_name: "fs",
      tools: [
        {
          name: "read_file",
          description: "Reads a file",
          inputSchema: {"type" => "object", "properties" => {"path" => {"type" => "string"}}}
        }
      ],
      resources: [
        {
          uri: "fs://docs/foo.md",
          name: "Project README",
          description: "Top-level README",
          mimeType: "text/markdown"
        }
      ],
      prompts: [
        {
          name: "summarize",
          description: "Summarize a file",
          arguments: [{"name" => "path", "required" => true}]
        }
      ]
    )
    @weather_transport = build_transport(
      server_name: "weather",
      tools: [{name: "current", description: "Current weather", inputSchema: {"type" => "object"}}]
      # no resources, no prompts -- exercises graceful degradation
    )
    @fs_client = build_client(@fs_transport)
    @weather_client = build_client(@weather_transport)
    @bridge = build_bridge_with_clients([@fs_client, @weather_client])
  end

  def test_tools_returns_namespaced_definitions_in_groq_format
    names = @bridge.tools.map { |t| t[:function][:name] }

    assert_includes(names, "fs__read_file")
    assert_includes(names, "weather__current")
  end

  def test_tools_includes_synthetic_read_resource_for_servers_with_resources
    names = @bridge.tools.map { |t| t[:function][:name] }

    assert_includes(names, "fs__read_resource")
    refute_includes(names, "weather__read_resource", "weather server has no resources, should not get a synthetic tool")
  end

  def test_call_dispatches_real_tool_to_owning_server
    @fs_transport.on_send do |outbound, transport|
      next unless outbound[:id] && outbound[:method] == "tools/call"
      transport.inject(
        {"jsonrpc" => "2.0", "id" => outbound[:id], "result" => {"content" => [{"type" => "text", "text" => "ok"}]}}
      )
    end

    result = @bridge.call("fs__read_file", {"path" => "/tmp/x"})

    assert_equal("ok", result["content"].first["text"])
  end

  def test_call_accepts_json_string_arguments
    @fs_transport.on_send do |outbound, transport|
      next unless outbound[:method] == "tools/call"
      assert_equal({"path" => "/tmp/y"}, outbound[:params][:arguments])
      transport.inject({"jsonrpc" => "2.0", "id" => outbound[:id], "result" => {"ok" => true}})
    end

    result = @bridge.call("fs__read_file", "{\"path\":\"/tmp/y\"}")

    assert(result["ok"])
  end

  def test_call_routes_synthetic_read_resource_to_resources_read
    seen_request = nil
    @fs_transport.on_send do |outbound, transport|
      next unless outbound[:id] && outbound[:method] == "resources/read"
      seen_request = outbound
      transport.inject({"jsonrpc" => "2.0", "id" => outbound[:id], "result" => {"contents" => [{"text" => "hello"}]}})
    end

    result = @bridge.call("fs__read_resource", {"uri" => "fs://docs/foo.md"})

    assert_equal("fs://docs/foo.md", seen_request[:params][:uri])
    assert_equal("hello", result["contents"].first["text"])
  end

  def test_resources_returns_inventory_with_server
    inventory = @bridge.resources

    assert_equal(1, inventory.size)
    assert_equal("fs", inventory.first[:server])
    assert_equal("fs://docs/foo.md", inventory.first[:resource].uri)
  end

  def test_prompts_returns_inventory_with_namespaced_name
    inventory = @bridge.prompts

    assert_equal(1, inventory.size)
    assert_equal("fs__summarize", inventory.first[:namespaced_name])
    assert_equal("summarize", inventory.first[:prompt].name)
  end

  def test_get_prompt_renders_via_prompts_get
    @fs_transport.on_send do |outbound, transport|
      next unless outbound[:id] && outbound[:method] == "prompts/get"
      assert_equal("summarize", outbound[:params][:name])
      transport.inject(
        {"jsonrpc" => "2.0", "id" => outbound[:id], "result" => {"messages" => [{"role" => "user", "content" => "hi"}]}}
      )
    end

    result = @bridge.get_prompt("fs__summarize", {path: "/tmp/x"})

    assert_equal("hi", result["messages"].first["content"])
  end

  def test_read_resource_directly
    @fs_transport.on_send do |outbound, transport|
      next unless outbound[:id] && outbound[:method] == "resources/read"
      transport.inject({"jsonrpc" => "2.0", "id" => outbound[:id], "result" => {"contents" => [{"text" => "x"}]}})
    end

    result = @bridge.read_resource("fs://docs/foo.md")

    assert_equal("x", result["contents"].first["text"])
  end

  def test_unknown_tool_raises
    assert_raises(GroqRuby::MCP::UnknownToolError) { @bridge.call("nonexistent__nope", {}) }
  end

  def test_unknown_resource_raises
    assert_raises(GroqRuby::MCP::UnknownToolError) { @bridge.read_resource("fs://nope") }
  end

  def test_unknown_prompt_raises
    assert_raises(GroqRuby::MCP::UnknownToolError) { @bridge.get_prompt("fs__nope") }
  end

  def test_stop_stops_every_client
    @bridge.stop

    assert(@fs_transport.stopped?)
    assert(@weather_transport.stopped?)
  end

  private

  def build_transport(server_name:, tools:, resources: nil, prompts: nil)
    transport = GroqRubyTest::FakeMcpTransport.new
    transport.on_send do |outbound, t|
      next unless outbound[:id]
      case outbound[:method]
      when "initialize"
        t.inject(
          {
            "jsonrpc" => "2.0",
            "id" => outbound[:id],
            "result" => {
              "protocolVersion" => GroqRuby::MCP::PROTOCOL_VERSION,
              "capabilities" => capabilities_for(tools, resources, prompts),
              "serverInfo" => {"name" => server_name, "version" => "0.0.1"}
            }
          }
        )
      when "tools/list"
        t.inject(
          {
            "jsonrpc" => "2.0",
            "id" => outbound[:id],
            "result" => {"tools" => tools.map { |h| h.transform_keys(&:to_s) }}
          }
        )
      when "resources/list"
        t.inject(method_not_found_or(resources, outbound[:id], "resources"))
      when "prompts/list"
        t.inject(method_not_found_or(prompts, outbound[:id], "prompts"))
      end
    end

    transport
  end

  def capabilities_for(tools, resources, prompts)
    caps = {}
    caps["tools"] = {} if tools && !tools.empty?
    caps["resources"] = {} if resources
    caps["prompts"] = {} if prompts
    caps
  end

  def method_not_found_or(items, id, key)
    if items.nil?
      return {"jsonrpc" => "2.0", "id" => id, "error" => {"code" => -32601, "message" => "method not found"}}
    end

    {"jsonrpc" => "2.0", "id" => id, "result" => {key => items.map { |h| h.transform_keys(&:to_s) }}}
  end

  def build_client(transport)
    client = GroqRuby::MCP::Client.new(transport, request_timeout: 1.0)
    client.initialize_session
    client
  end

  def build_bridge_with_clients(clients)
    bridge = GroqRuby::MCP::Bridge.allocate
    bridge.instance_variable_set(:@clients, clients)
    bridge.instance_variable_set(:@tool_index, build_tool_index_for(clients))
    bridge.instance_variable_set(:@resource_index, build_resource_index_for(clients))
    bridge.instance_variable_set(:@prompt_index, build_prompt_index_for(clients))
    bridge
  end

  def build_tool_index_for(clients)
    clients.each_with_object({}) do |client, acc|
      tools = safe(client) { client.tools_list }
      tools.each { |tool|
        acc["#{client.server_name}__#{tool.name}"] = {client: client, tool: tool, server_name: client.server_name}
      }
    end
  end

  def build_resource_index_for(clients)
    clients.each_with_object({}) do |client, acc|
      resources = safe(client) { client.resources_list }
      resources.each { |r|
        acc["#{client.server_name}__#{r.uri}"] = {client: client, resource: r, server_name: client.server_name}
      }
    end
  end

  def build_prompt_index_for(clients)
    clients.each_with_object({}) do |client, acc|
      prompts = safe(client) { client.prompts_list }
      prompts.each { |p|
        acc["#{client.server_name}__#{p.name}"] = {client: client, prompt: p, server_name: client.server_name}
      }
    end
  end

  def safe(_client)
    yield
  rescue GroqRuby::MCP::JsonRpcError
    []
  end
end
