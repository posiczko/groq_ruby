require "test_helper"
require "support/fake_mcp_transport"

class TestMcpClient < Minitest::Test
  def setup
    @transport = GroqRubyTest::FakeMcpTransport.new
    @transport.on_send do |outbound, transport|
      next unless outbound[:id]
      next transport.inject(initialize_response(outbound[:id])) if outbound[:method] == "initialize"
      next transport.inject(tools_list_response(outbound[:id])) if outbound[:method] == "tools/list"
      next transport.inject(tools_call_response(outbound[:id])) if outbound[:method] == "tools/call"
    end

    @client = GroqRuby::MCP::Client.new(@transport, request_timeout: 1.0)
  end

  def test_initialize_session_sends_handshake_and_records_server_info
    @client.initialize_session

    init_request = @transport.sent.first
    assert_equal("initialize", init_request[:method])
    assert_equal(GroqRuby::MCP::PROTOCOL_VERSION, init_request[:params][:protocolVersion])

    initialized_notification = @transport.sent.find { |m| m[:method] == "notifications/initialized" }
    refute_nil(initialized_notification)

    assert_equal("test-server", @client.server_name)
    assert_equal("1.2.3", @client.server_version)
  end

  def test_tools_list_returns_typed_tools
    @client.initialize_session

    tools = @client.tools_list

    assert_equal(1, tools.size)
    assert_kind_of(GroqRuby::MCP::Tool, tools.first)
    assert_equal("echo", tools.first.name)
    assert_equal({"type" => "object", "properties" => {"text" => {"type" => "string"}}}, tools.first.input_schema)
  end

  def test_tools_call_returns_result
    @client.initialize_session

    result = @client.tools_call(name: "echo", arguments: {text: "hi"})

    assert_equal("hi", result["content"].first["text"])
  end

  def test_jsonrpc_error_is_raised
    @transport.on_send do |outbound, transport|
      next transport.inject(initialize_response(outbound[:id])) if outbound[:method] == "initialize"
      transport.inject(
        {"jsonrpc" => "2.0", "id" => outbound[:id], "error" => {"code" => -32601, "message" => "method not found"}}
      )
    end

    @client.initialize_session

    error = assert_raises(GroqRuby::MCP::JsonRpcError) { @client.tools_list }

    assert_equal(-32601, error.code)
    assert_includes(error.message, "method not found")
  end

  def test_request_timeout_raises
    @transport.on_send do |outbound, transport|
      transport.inject(initialize_response(outbound[:id])) if outbound[:method] == "initialize"
      # tools/list intentionally not answered
    end

    @client.initialize_session

    assert_raises(GroqRuby::MCP::TimeoutError) { @client.tools_list }
  end

  def test_stop_delegates_to_transport
    @client.stop

    assert(@transport.stopped?)
  end

  private

  def initialize_response(id)
    {
      "jsonrpc" => "2.0",
      "id" => id,
      "result" => {
        "protocolVersion" => GroqRuby::MCP::PROTOCOL_VERSION,
        "capabilities" => {"tools" => {}},
        "serverInfo" => {"name" => "test-server", "version" => "1.2.3"}
      }
    }
  end

  def tools_list_response(id)
    {
      "jsonrpc" => "2.0",
      "id" => id,
      "result" => {
        "tools" => [
          {
            "name" => "echo",
            "description" => "Echoes the input",
            "inputSchema" => {"type" => "object", "properties" => {"text" => {"type" => "string"}}}
          }
        ]
      }
    }
  end

  def tools_call_response(id)
    {
      "jsonrpc" => "2.0",
      "id" => id,
      "result" => {"content" => [{"type" => "text", "text" => "hi"}], "isError" => false}
    }
  end
end
