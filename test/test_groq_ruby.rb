require "test_helper"

class TestGroqRuby < Minitest::Test
  def test_version_present
    refute_nil(GroqRuby::VERSION)
  end

  def test_module_client_helper_constructs_a_client
    ENV["GROQ_API_KEY"] = "k"
    client = GroqRuby.client

    assert_kind_of(GroqRuby::Client, client)
  ensure
    ENV.delete("GROQ_API_KEY")
  end
end
