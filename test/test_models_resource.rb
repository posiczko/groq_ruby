require "test_helper"

class TestModelsResource < Minitest::Test
  def setup
    @client = GroqRuby::Client.new(api_key: "k", base_url: "https://api.groq.test")
  end

  def test_list_returns_typed_model_list
    body = {
      "object" => "list",
      "data" => [
        {
          "id" => "m1",
          "object" => "model",
          "owned_by" => "groq",
          "created" => 1,
          "active" => true,
          "context_window" => 8192
        }
      ]
    }
    stub_request(:get, "https://api.groq.test/openai/v1/models")
      .to_return(status: 200, body: JSON.generate(body), headers: {"Content-Type" => "application/json"})

    response = @client.models.list

    assert_kind_of(GroqRuby::Models::ModelList, response)
    assert_equal("m1", response.data.first.id)
  end

  def test_retrieve_returns_typed_model
    body = {
      "id" => "m1",
      "object" => "model",
      "owned_by" => "groq",
      "created" => 1,
      "active" => true,
      "context_window" => 8192
    }
    stub_request(:get, "https://api.groq.test/openai/v1/models/m1")
      .to_return(status: 200, body: JSON.generate(body), headers: {"Content-Type" => "application/json"})

    response = @client.models.retrieve("m1")

    assert_kind_of(GroqRuby::Models::Model, response)
    assert_equal("m1", response.id)
  end

  def test_delete_returns_typed_model_deleted
    body = {"id" => "m1", "object" => "model", "deleted" => true}
    stub_request(:delete, "https://api.groq.test/openai/v1/models/m1")
      .to_return(status: 200, body: JSON.generate(body), headers: {"Content-Type" => "application/json"})

    response = @client.models.delete("m1")

    assert_kind_of(GroqRuby::Models::ModelDeleted, response)
    assert(response.deleted)
  end
end
