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

    assert_kind_of(GroqRuby::Models::ChatCompletion, response)
    assert_equal("Hi there!", response.choices.first.message.content)
    assert_equal(8, response.usage.total_tokens)
  end

  def test_missing_required_param_raises_parameter_error
    error = assert_raises(GroqRuby::ParameterError) do
      @client.chat.completions.create(model: "llama-3.3-70b-versatile")
    end

    assert_includes(error.messages.keys, :messages)
  end

  def test_unknown_param_raises_parameter_error
    error = assert_raises(GroqRuby::ParameterError) do
      @client.chat.completions.create(
        model: "m",
        messages: [{role: "user", content: "Hi"}],
        temprature: 0.5
      )
    end

    assert_equal({temprature: ["is not a supported parameter"]}, error.messages)
  end

  def test_unknown_and_invalid_params_are_reported_together
    error = assert_raises(GroqRuby::ParameterError) do
      @client.chat.completions.create(model: "m", temprature: 0.5)
    end

    assert_equal(%i[messages temprature], error.messages.keys.sort)
  end

  def test_unknown_keys_nested_inside_params_are_allowed
    stub_request(:post, "https://api.groq.test/openai/v1/chat/completions")
      .to_return(status: 200, body: JSON.generate(COMPLETION_BODY))

    @client.chat.completions.create(
      model: "m",
      messages: [{role: "user", content: "Hi", future_key: 1}],
      response_format: {type: "json_object", future_key: 1}
    )

    assert_requested(:post, "https://api.groq.test/openai/v1/chat/completions") do |request|
      body = JSON.parse(request.body)
      body["messages"].first["future_key"] == 1 && body["response_format"]["future_key"] == 1
    end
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

  def test_groq_specific_params_reach_the_api
    stub_request(:post, "https://api.groq.test/openai/v1/chat/completions")
      .to_return(status: 200, body: JSON.generate(COMPLETION_BODY))
    params = {
      citation_options: "enabled",
      compound_custom: {tools: {enabled_tools: ["web_search"]}},
      disable_tool_validation: true,
      documents: [{id: "d1", source: {type: "text", text: "Groq makes LPUs."}}],
      exclude_domains: ["a.test"],
      function_call: "auto",
      functions: [{name: "lookup"}],
      include_domains: ["b.test"],
      include_reasoning: false,
      search_settings: {country: "france", include_images: false},
      store: false
    }

    @client.chat.completions.create(model: "groq/compound", messages: [{role: "user", content: "Hi"}], **params)

    assert_requested(:post, "https://api.groq.test/openai/v1/chat/completions") do |request|
      body = JSON.parse(request.body, symbolize_names: true)
      body.slice(*params.keys) == params
    end
  end

  def test_invalid_citation_options_raises_parameter_error
    error = assert_raises(GroqRuby::ParameterError) do
      @client.chat.completions.create(
        model: "m",
        messages: [{role: "user", content: "Hi"}],
        citation_options: "sometimes"
      )
    end

    assert_includes(error.messages.keys, :citation_options)
  end

  def test_nil_reasoning_effort_is_sent_as_null
    stub_request(:post, "https://api.groq.test/openai/v1/chat/completions")
      .to_return(status: 200, body: JSON.generate(COMPLETION_BODY))

    @client.chat.completions.create(
      model: "qwen/qwen3.8-27b",
      messages: [{role: "user", content: "Hi"}],
      reasoning_effort: nil
    )

    assert_requested(:post, "https://api.groq.test/openai/v1/chat/completions") do |request|
      body = JSON.parse(request.body)
      body.key?("reasoning_effort") && body["reasoning_effort"].nil?
    end
  end

  def test_unknown_reasoning_effort_raises_parameter_error
    error = assert_raises(GroqRuby::ParameterError) do
      @client.chat.completions.create(
        model: "qwen/qwen3.8-27b",
        messages: [{role: "user", content: "Hi"}],
        reasoning_effort: "extreme"
      )
    end

    assert_includes(error.messages.keys, :reasoning_effort)
  end

  def test_authentication_error_propagates
    stub_request(:post, "https://api.groq.test/openai/v1/chat/completions")
      .to_return(
        status: 401,
        body: "{\"error\":{\"message\":\"invalid key\"}}",
        headers: {"Content-Type" => "application/json"}
      )

    error = assert_raises(GroqRuby::AuthenticationError) do
      @client.chat.completions.create(model: "m", messages: [{role: "user", content: "x"}])
    end

    assert_equal("invalid key", error.message)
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

    assert_equal(2, chunks.size)
    assert_equal("Hel", chunks.first.choices.first.delta.content)
    assert_equal("lo", chunks.last.choices.first.delta.content)
  end

  def test_streaming_error_event_raises_after_earlier_chunks
    stub_stream(
      <<~SSE
        data: {"id":"c1","choices":[{"index":0,"delta":{"content":"Hel"}}]}

        event: error
        data: {"error":{"message":"model overloaded","code":"over_capacity"}}

      SSE
    )
    chunks = []

    error = assert_raises(GroqRuby::APIError) do
      @client.chat.completions.create(model: "m", messages: [{role: "user", content: "Hi"}], stream: true) { |chunk|
        chunks << chunk
      }
    end

    assert_equal(1, chunks.size)
    assert_equal("model overloaded", error.message)
    assert_equal("over_capacity", error.body["code"])
  end

  def test_streaming_error_without_message_uses_fallback
    stub_stream("data: {\"error\":\"boom\"}\n\n")

    error = assert_raises(GroqRuby::APIError) do
      @client.chat.completions.create(model: "m", messages: [{role: "user", content: "Hi"}], stream: true).to_a
    end

    assert_equal("An error occurred during streaming", error.message)
    assert_equal("boom", error.body)
  end

  private

  def stub_stream(sse)
    stub_request(:post, "https://api.groq.test/openai/v1/chat/completions")
      .to_return(status: 200, body: sse, headers: {"Content-Type" => "text/event-stream"})
  end
end
