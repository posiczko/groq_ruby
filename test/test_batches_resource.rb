require "test_helper"

class TestBatchesResource < Minitest::Test
  BATCH_BODY = {
    "id" => "batch_1",
    "object" => "batch",
    "endpoint" => "/openai/v1/chat/completions",
    "input_file_id" => "file_1",
    "completion_window" => "24h",
    "status" => "validating",
    "created_at" => 1
  }.freeze

  def setup
    @client = GroqRuby::Client.new(api_key: "k", base_url: "https://api.groq.test")
  end

  def test_create_returns_typed_batch
    stub_request(:post, "https://api.groq.test/openai/v1/batches")
      .with(
        body: "{\"input_file_id\":\"file_1\",\"endpoint\":\"/openai/v1/chat/completions\",\"completion_window\":\"24h\"}"
      )
      .to_return(status: 200, body: JSON.generate(BATCH_BODY), headers: {"Content-Type" => "application/json"})

    response = @client
      .batches
      .create(input_file_id: "file_1", endpoint: "/openai/v1/chat/completions", completion_window: "24h")

    assert_kind_of(GroqRuby::Models::Batch, response)
    assert_equal("batch_1", response.id)
  end

  def test_retrieve_returns_typed_batch
    stub_request(:get, "https://api.groq.test/openai/v1/batches/batch_1")
      .to_return(status: 200, body: JSON.generate(BATCH_BODY), headers: {"Content-Type" => "application/json"})

    response = @client.batches.retrieve("batch_1")

    assert_kind_of(GroqRuby::Models::Batch, response)
  end

  def test_cancel_posts_and_returns_typed_batch
    stub_request(:post, "https://api.groq.test/openai/v1/batches/batch_1/cancel")
      .to_return(status: 200, body: JSON.generate(BATCH_BODY), headers: {"Content-Type" => "application/json"})

    response = @client.batches.cancel("batch_1")

    assert_kind_of(GroqRuby::Models::Batch, response)
  end
end
