require "test_helper"

class TestTransport < Minitest::Test
  def setup
    @config = GroqRuby::Configuration.from_env(api_key: "test-key", base_url: "https://api.groq.test")
    @transport = GroqRuby::Transport.new(@config)
  end

  def test_buffered_request_returns_decoded_json
    stub_request(:post, "https://api.groq.test/openai/v1/echo")
      .with(headers: {"Authorization" => "Bearer test-key"}, body: "{\"hello\":\"world\"}")
      .to_return(status: 200, body: "{\"ok\":true}", headers: {"Content-Type" => "application/json"})

    request = GroqRuby::Request.new(method: :post, path: "/openai/v1/echo", body: {hello: "world"})

    result = @transport.call(request)

    assert(result.success?)
    assert_equal({"ok" => true}, result.value!.body)
  end

  def test_4xx_returns_failure_with_mapped_error
    stub_request(:post, "https://api.groq.test/openai/v1/anything")
      .to_return(
        status: 401,
        body: "{\"error\":{\"message\":\"bad key\"}}",
        headers: {"Content-Type" => "application/json"}
      )

    request = GroqRuby::Request.new(method: :post, path: "/openai/v1/anything", body: {})

    result = @transport.call(request)

    assert(result.failure?)
    assert_kind_of(GroqRuby::AuthenticationError, result.failure)
    assert_equal("bad key", result.failure.message)
  end

  def test_timeout_is_translated
    stub_request(:get, "https://api.groq.test/timeout").to_timeout

    request = GroqRuby::Request.new(method: :get, path: "/timeout")

    result = @transport.call(request)

    assert(result.failure?)
    assert_kind_of(GroqRuby::APITimeoutError, result.failure)
  end

  def test_binary_accept_returns_raw_body
    stub_request(:get, "https://api.groq.test/audio").to_return(status: 200, body: "\x00\x01\x02\x03")

    request = GroqRuby::Request.new(method: :get, path: "/audio")

    result = @transport.call(request, accept: :binary)

    assert(result.success?)
    assert_equal("\x00\x01\x02\x03", result.value!.body)
  end

  def test_query_string_is_appended
    stub_request(:get, "https://api.groq.test/list?after=1&limit=10").to_return(status: 200, body: "{}")

    request = GroqRuby::Request.new(method: :get, path: "/list", query: {after: 1, limit: 10})

    @transport.call(request)

    assert_requested(:get, "https://api.groq.test/list?after=1&limit=10")
  end

  def test_custom_headers_are_sent_and_override_built_in_headers
    client = GroqRuby::Client.new(
      api_key: "k",
      base_url: "https://api.groq.test",
      default_headers: {"X-Tenant" => "acme", "authorization" => "Bearer proxy-token"}
    )
    stub_request(:get, "https://api.groq.test/openai/v1/models").to_return(status: 200, body: "{\"data\":[]}")

    client.models.list

    assert_requested(
      :get,
      "https://api.groq.test/openai/v1/models",
      headers: {"X-Tenant" => "acme", "Authorization" => "Bearer proxy-token"}
    )
  end
end
