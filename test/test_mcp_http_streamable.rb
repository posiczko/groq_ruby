require "test_helper"

class TestMcpHttpStreamable < Minitest::Test
  URL = "https://mcp.example.test/mcp".freeze

  def setup
    @config = GroqRuby::MCP::HttpServerConfig.new(
      name: "test",
      url: URL,
      headers: {"Authorization" => "Bearer xyz"}
    )
    @transport = GroqRuby::MCP::Transports::HttpStreamable.new(@config, protocol_version: "2025-11-25")
    @received = Queue.new
    @transport.on_message { |msg| @received << msg }
    # Default catch-all so a session-terminating DELETE during teardown
    # never trips WebMock. Tests that assert on DELETE register a more
    # specific stub which takes precedence.
    stub_request(:delete, URL).to_return(status: 200)
  end

  def teardown
    @transport.stop
    super
  end

  def test_post_sends_json_body_with_required_headers
    stub_request(:post, URL)
      .with(
        body: {jsonrpc: "2.0", id: 1, method: "ping"},
        headers: {
          "Content-Type" => "application/json",
          "Accept" => "application/json, text/event-stream",
          "Mcp-Protocol-Version" => "2025-11-25",
          "Authorization" => "Bearer xyz"
        }
      )
      .to_return(
        status: 200,
        headers: {"Content-Type" => "application/json"},
        body: JSON.generate({jsonrpc: "2.0", id: 1, result: {ok: true}})
      )

    @transport.send_message({jsonrpc: "2.0", id: 1, method: "ping"})

    msg = pop_with_timeout
    assert_equal(1, msg["id"])
    assert_equal({"ok" => true}, msg["result"])
  end

  def test_dispatches_sse_response_frames
    sse_body = "event: message\ndata: #{JSON.generate({jsonrpc: "2.0", id: 7, result: {hello: "world"}})}\n\n"
    stub_request(:post, URL)
      .to_return(status: 200, headers: {"Content-Type" => "text/event-stream"}, body: sse_body)

    @transport.send_message({jsonrpc: "2.0", id: 7, method: "ping"})

    msg = pop_with_timeout
    assert_equal({"hello" => "world"}, msg["result"])
  end

  def test_captures_and_echoes_session_id
    stub_request(:post, URL)
      .with { |req| !req.headers["Mcp-Session-Id"] }
      .to_return(
        status: 200,
        headers: {"Content-Type" => "application/json", "Mcp-Session-Id" => "sess-abc"},
        body: JSON.generate({jsonrpc: "2.0", id: 1, result: {}})
      )

    @transport.send_message({jsonrpc: "2.0", id: 1, method: "initialize"})
    pop_with_timeout

    assert_equal("sess-abc", @transport.session_id)

    echo_stub = stub_request(:post, URL)
      .with(headers: {"Mcp-Session-Id" => "sess-abc"})
      .to_return(
        status: 200,
        headers: {"Content-Type" => "application/json"},
        body: JSON.generate({jsonrpc: "2.0", id: 2, result: {}})
      )

    @transport.send_message({jsonrpc: "2.0", id: 2, method: "tools/list"})
    pop_with_timeout

    assert_requested(echo_stub)
  end

  def test_202_response_does_not_dispatch
    stub_request(:post, URL).to_return(status: 202, body: "")

    @transport.send_message({jsonrpc: "2.0", method: "notifications/initialized"})

    # Allow the request thread to run.
    sleep(0.05)
    assert(@received.empty?, "expected no message dispatched for 202 response")
  end

  def test_stop_sends_delete_with_session_id
    stub_request(:post, URL).to_return(
      status: 200,
      headers: {"Content-Type" => "application/json", "Mcp-Session-Id" => "sess-xyz"},
      body: JSON.generate({jsonrpc: "2.0", id: 1, result: {}})
    )
    delete_stub = stub_request(:delete, URL).with(headers: {"Mcp-Session-Id" => "sess-xyz"}).to_return(status: 200)

    @transport.send_message({jsonrpc: "2.0", id: 1, method: "initialize"})
    pop_with_timeout

    @transport.stop

    assert_requested(delete_stub)
  end

  def test_stop_without_session_skips_delete
    stub_request(:post, URL).to_return(
      status: 200,
      headers: {"Content-Type" => "application/json"},
      body: JSON.generate({jsonrpc: "2.0", id: 1, result: {}})
    )

    @transport.send_message({jsonrpc: "2.0", id: 1, method: "initialize"})
    pop_with_timeout

    @transport.stop
    assert_not_requested(:delete, URL)
  end

  def test_http_error_synthesises_error_frame
    stub_request(:post, URL).to_return(status: 500, body: "boom")

    @transport.send_message({jsonrpc: "2.0", id: 99, method: "ping"})

    msg = pop_with_timeout
    assert_equal(99, msg["id"])
    assert_includes(msg["error"]["message"], "HTTP 500")
  end

  def test_send_message_after_stop_is_noop
    @transport.stop
    @transport.send_message({jsonrpc: "2.0", id: 1, method: "ping"})

    sleep(0.05)
    assert_not_requested(:post, URL)
  end

  def test_client_connect_with_http_config_completes_handshake_and_lists_tools
    # drop the setup transport; we'll let Client.connect build its own
    @transport.stop

    init_stub = stub_request(:post, URL)
      .with { |req| JSON.parse(req.body)["method"] == "initialize" }
      .to_return(
        status: 200,
        headers: {"Content-Type" => "application/json", "Mcp-Session-Id" => "sess-1"},
        body: -> (req) {
          id = JSON.parse(req.body)["id"]
          JSON.generate(
            jsonrpc: "2.0",
            id: id,
            result: {
              protocolVersion: "2025-11-25",
              capabilities: {tools: {}},
              serverInfo: {name: "remote-server", version: "9.9.9"}
            }
          )
        }
      )
    initialized_stub = stub_request(:post, URL)
      .with { |req| JSON.parse(req.body)["method"] == "notifications/initialized" }
      .to_return(status: 202, body: "")
    tools_stub = stub_request(:post, URL)
      .with { |req|
        body = JSON.parse(req.body)
        body["method"] == "tools/list" && req.headers["Mcp-Session-Id"] == "sess-1"
      }
      .to_return(
        status: 200,
        headers: {"Content-Type" => "application/json"},
        body: -> (req) {
          id = JSON.parse(req.body)["id"]
          JSON.generate(
            jsonrpc: "2.0",
            id: id,
            result: {tools: [{name: "echo", description: "echoes", inputSchema: {type: "object"}}]}
          )
        }
      )

    config = GroqRuby::MCP::HttpServerConfig.new(name: "remote", url: URL)
    client = GroqRuby::MCP::Client.connect(config, request_timeout: 2.0)

    assert_kind_of(GroqRuby::MCP::Protocol::V2025_11_25, client.protocol)
    assert_equal("remote-server", client.server_name)

    tools = client.tools_list

    assert_equal(1, tools.size)
    assert_equal("echo", tools.first.name)
    assert_requested(init_stub)
    assert_requested(initialized_stub)
    assert_requested(tools_stub)
  ensure
    client&.stop
  end

  private

  def pop_with_timeout(seconds = 2)
    @received.pop(timeout: seconds).tap { |m| flunk("no message received within #{seconds}s") if m.nil? }
  end
end
