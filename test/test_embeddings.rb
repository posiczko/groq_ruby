require "test_helper"

class TestEmbeddings < Minitest::Test
  RESPONSE_BODY = {
    "object" => "list",
    "model" => "nomic-embed-text-v1_5",
    "data" => [
      {"object" => "embedding", "index" => 0, "embedding" => [0.1, 0.2, 0.3]}
    ],
    "usage" => {"prompt_tokens" => 4, "total_tokens" => 4}
  }.freeze

  def setup
    @client = GroqRuby::Client.new(api_key: "k", base_url: "https://api.groq.test")
  end

  def test_create_returns_typed_embedding_response
    stub_request(:post, "https://api.groq.test/openai/v1/embeddings")
      .with(body: "{\"model\":\"nomic-embed-text-v1_5\",\"input\":\"hello\"}")
      .to_return(status: 200, body: JSON.generate(RESPONSE_BODY), headers: {"Content-Type" => "application/json"})

    response = @client.embeddings.create(model: "nomic-embed-text-v1_5", input: "hello")

    assert_kind_of(GroqRuby::Models::CreateEmbeddingResponse, response)
    assert_equal([0.1, 0.2, 0.3], response.data.first.embedding)
    assert_equal(4, response.usage.total_tokens)
  end

  def test_missing_input_raises_parameter_error
    assert_raises(GroqRuby::ParameterError) do
      @client.embeddings.create(model: "nomic-embed-text-v1_5")
    end
  end
end
