require "test_helper"
require "support/fake_mcp_transport"

class TestMcpProtocol < Minitest::Test
  def test_default_returns_v2024_11_05_instance
    protocol = GroqRuby::MCP::Protocol.default

    assert_kind_of(GroqRuby::MCP::Protocol::V2024_11_05, protocol)
    assert_equal("2024-11-05", protocol.version)
  end

  def test_for_known_version_returns_class
    assert_equal(GroqRuby::MCP::Protocol::V2024_11_05, GroqRuby::MCP::Protocol.for("2024-11-05"))
  end

  def test_for_unknown_version_returns_nil
    assert_nil(GroqRuby::MCP::Protocol.for("1999-01-01"))
  end

  def test_initialize_params_shape
    protocol = GroqRuby::MCP::Protocol::V2024_11_05.new

    params = protocol.initialize_params(client_info: {name: "groq_ruby", version: "x"})

    assert_equal("2024-11-05", params[:protocolVersion])
    assert_equal({}, params[:capabilities])
    assert_equal({name: "groq_ruby", version: "x"}, params[:clientInfo])
  end

  def test_client_default_protocol_is_v2024_11_05
    transport = GroqRubyTest::FakeMcpTransport.new
    client = GroqRuby::MCP::Client.new(transport)

    assert_kind_of(GroqRuby::MCP::Protocol::V2024_11_05, client.protocol)
  end

  def test_client_accepts_explicit_protocol
    transport = GroqRubyTest::FakeMcpTransport.new
    custom = GroqRuby::MCP::Protocol::V2024_11_05.new

    client = GroqRuby::MCP::Client.new(transport, protocol: custom)

    assert_same(custom, client.protocol)
  end
end
