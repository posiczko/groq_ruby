require "test_helper"

class TestConfiguration < Minitest::Test
  def test_explicit_api_key_is_kept
    config = GroqRuby::Configuration.from_env(api_key: "explicit-key")

    assert_equal "explicit-key", config.api_key
  end

  def test_api_key_falls_back_to_env
    ENV["GROQ_API_KEY"] = "env-key"
    config = GroqRuby::Configuration.from_env

    assert_equal "env-key", config.api_key
  ensure
    ENV.delete("GROQ_API_KEY")
  end

  def test_missing_api_key_raises
    ENV.delete("GROQ_API_KEY")

    assert_raises(GroqRuby::ConfigurationError) { GroqRuby::Configuration.from_env }
  end

  def test_default_base_url
    config = GroqRuby::Configuration.from_env(api_key: "k")

    assert_equal "https://api.groq.com", config.base_url
  end

  def test_default_headers_contain_bearer_and_user_agent
    config = GroqRuby::Configuration.from_env(api_key: "secret")

    headers = config.default_headers
    assert_equal "Bearer secret", headers["Authorization"]
    assert_match(/groq_ruby/, headers["User-Agent"])
    assert_equal "application/json", headers["Accept"]
  end
end
