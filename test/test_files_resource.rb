require "test_helper"
require "stringio"

class TestFilesResource < Minitest::Test
  def setup
    @client = GroqRuby::Client.new(api_key: "k", base_url: "https://api.groq.test")
  end

  def test_create_uploads_multipart
    body = {
      "id" => "file_1",
      "object" => "file",
      "bytes" => 11,
      "created_at" => 1,
      "filename" => "data.jsonl",
      "purpose" => "batch"
    }
    stub_request(:post, "https://api.groq.test/openai/v1/files")
      .with(headers: {"Content-Type" => /multipart\/form-data; boundary=/})
      .to_return(status: 200, body: JSON.generate(body), headers: {"Content-Type" => "application/json"})

    file = StringIO.new("jsonl bytes")
    response = @client.files.create(file: file, filename: "data.jsonl", purpose: "batch")

    assert_kind_of(GroqRuby::Models::FileObject, response)
    assert_equal("file_1", response.id)
  end

  def test_list_returns_file_list
    body = {
      "object" => "list",
      "data" => [
        {
          "id" => "file_1",
          "object" => "file",
          "bytes" => 11,
          "created_at" => 1,
          "filename" => "x.jsonl",
          "purpose" => "batch"
        }
      ]
    }
    stub_request(:get, "https://api.groq.test/openai/v1/files")
      .to_return(status: 200, body: JSON.generate(body), headers: {"Content-Type" => "application/json"})

    response = @client.files.list

    assert_kind_of(GroqRuby::Models::FileList, response)
    assert_equal(1, response.data.size)
  end

  def test_content_returns_raw_bytes
    stub_request(:get, "https://api.groq.test/openai/v1/files/file_1/content")
      .to_return(status: 200, body: "raw\x00bytes")

    response = @client.files.content("file_1")

    assert_equal("raw\x00bytes", response)
  end

  def test_delete_returns_file_deleted
    stub_request(:delete, "https://api.groq.test/openai/v1/files/file_1")
      .to_return(
        status: 200,
        body: JSON.generate({"id" => "file_1", "object" => "file", "deleted" => true}),
        headers: {"Content-Type" => "application/json"}
      )

    response = @client.files.delete("file_1")

    assert_kind_of(GroqRuby::Models::FileDeleted, response)
    assert(response.deleted)
  end

  def test_invalid_purpose_raises
    assert_raises(GroqRuby::ParameterError) do
      @client.files.create(file: StringIO.new("x"), filename: "x.jsonl", purpose: "invalid")
    end
  end
end
