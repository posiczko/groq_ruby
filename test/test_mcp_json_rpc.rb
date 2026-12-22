require "test_helper"

class TestMcpJsonRpc < Minitest::Test
  def test_request_includes_jsonrpc_id_method
    payload = GroqRuby::MCP::JsonRpc.request(id: 1, method: "tools/list")

    assert_equal({jsonrpc: "2.0", id: 1, method: "tools/list"}, payload)
  end

  def test_request_includes_params_when_present
    payload = GroqRuby::MCP::JsonRpc.request(id: 2, method: "tools/call", params: {name: "x"})

    assert_equal({name: "x"}, payload[:params])
  end

  def test_notification_omits_id
    payload = GroqRuby::MCP::JsonRpc.notification(method: "notifications/initialized")

    refute(payload.key?(:id))
    assert_equal("notifications/initialized", payload[:method])
  end

  def test_classify_response
    msg = {"jsonrpc" => "2.0", "id" => 1, "result" => {}}

    assert_equal(:response, GroqRuby::MCP::JsonRpc.classify(msg))
  end

  def test_classify_response_with_error
    msg = {"jsonrpc" => "2.0", "id" => 1, "error" => {"code" => -1, "message" => "x"}}

    assert_equal(:response, GroqRuby::MCP::JsonRpc.classify(msg))
  end

  def test_classify_notification
    msg = {"jsonrpc" => "2.0", "method" => "notifications/x"}

    assert_equal(:notification, GroqRuby::MCP::JsonRpc.classify(msg))
  end

  def test_classify_invalid_when_jsonrpc_version_missing
    msg = {"id" => 1, "result" => {}}

    assert_equal(:invalid, GroqRuby::MCP::JsonRpc.classify(msg))
  end
end
