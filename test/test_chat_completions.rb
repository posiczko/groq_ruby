require "test_helper"

class TestChatCompletions < Minitest::Test
  COMPLETION_BODY = {
    "id" => "chatcmpl-1",
    "object" => "chat.completion",
    "created" => 1_700_000_000,
    "model" => "llama-3.3-70b-versatile",
    "choices" => [
      {
        "index" => 0,
        "message" => {"role" => "assistant", "content" => "Hi there!"},
        "finish_reason" => "stop"
      }
    ],
    "usage" => {"prompt_tokens" => 5, "completion_tokens" => 3, "total_tokens" => 8}
  }.freeze

  def setup
    @client = GroqRuby::Client.new(api_key: "k", base_url: "https://api.groq.test")
  end

  def test_create_returns_typed_chat_completion
    stub_request(:post, "https://api.groq.test/openai/v1/chat/completions")
      .to_return(status: 200, body: JSON.generate(COMPLETION_BODY), headers: {"Content-Type" => "application/json"})

    response = @client.chat.completions.create(
      model: "llama-3.3-70b-versatile",
      messages: [{role: "user", content: "Hello"}]
    )

    assert_kind_of GroqRuby::Models::ChatCompletion, response
    assert_equal "Hi there!", response.choices.first.message.content
    assert_equal 8, response.usage.total_tokens
  end

  def test_missing_required_param_raises_parameter_error
    error = assert_raises(GroqRuby::ParameterError) do
      @client.chat.completions.create(model: "llama-3.3-70b-versatile")
    end

    assert_includes error.messages.keys, :messages
  end

  def test_invalid_temperature_raises_parameter_error
    assert_raises(GroqRuby::ParameterError) do
      @client.chat.completions.create(
        model: "llama-3.3-70b-versatile",
        messages: [{role: "user", content: "Hi"}],
        temperature: 5.0
      )
    end
  end

  def test_authentication_error_propagates
    stub_request(:post, "https://api.groq.test/openai/v1/chat/completions")
      .to_return(status: 401, body: '{"error":{"message":"invalid key"}}', headers: {"Content-Type" => "application/json"})

    error = assert_raises(GroqRuby::AuthenticationError) do
      @client.chat.completions.create(model: "m", messages: [{role: "user", content: "x"}])
    end

    assert_equal "invalid key", error.message
  end

  def test_streaming_yields_typed_chunks
    sse = <<~SSE
      data: {"id":"c1","object":"chat.completion.chunk","created":1,"model":"m","choices":[{"index":0,"delta":{"role":"assistant","content":"Hel"},"finish_reason":null}]}

      data: {"id":"c1","object":"chat.completion.chunk","created":1,"model":"m","choices":[{"index":0,"delta":{"content":"lo"},"finish_reason":null}]}

      data: [DONE]

    SSE
    stub_request(:post, "https://api.groq.test/openai/v1/chat/completions")
      .to_return(status: 200, body: sse, headers: {"Content-Type" => "text/event-stream"})

    chunks = []
    @client.chat.completions.create(
      model: "m",
      messages: [{role: "user", content: "Hi"}],
      stream: true
    ) { |chunk| chunks << chunk }

    assert_equal 2, chunks.size
    assert_equal "Hel", chunks.first.choices.first.delta.content
    assert_equal "lo", chunks.last.choices.first.delta.content
  end
end
