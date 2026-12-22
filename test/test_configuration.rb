require "test_helper"

class TestConfiguration < Minitest::Test
  def test_explicit_api_key_is_kept
    config = GroqRuby::Configuration.from_env(api_key: "explicit-key")

    assert_equal("explicit-key", config.api_key)
  end

  def test_api_key_falls_back_to_env
    ENV["GROQ_API_KEY"] = "env-key"
    config = GroqRuby::Configuration.from_env

    assert_equal("env-key", config.api_key)
  ensure
    ENV.delete("GROQ_API_KEY")
  end

  def test_missing_api_key_raises
    ENV.delete("GROQ_API_KEY")

    assert_raises(GroqRuby::ConfigurationError) { GroqRuby::Configuration.from_env }
  end

  def test_default_base_url
    config = GroqRuby::Configuration.from_env(api_key: "k")

    assert_equal("https://api.groq.com", config.base_url)
  end

  def test_default_headers_contain_bearer_and_user_agent
    config = GroqRuby::Configuration.from_env(api_key: "secret")

    headers = config.default_headers
    assert_equal("Bearer secret", headers["Authorization"])
    assert_match(/groq_ruby/, headers["User-Agent"])
    assert_equal("application/json", headers["Accept"])
  end

  def test_custom_headers_are_empty_by_default
    config = GroqRuby::Configuration.from_env(api_key: "k")

    assert_empty(config.custom_headers)
  end

  def test_explicit_default_headers_are_sent
    config = GroqRuby::Configuration.from_env(api_key: "k", default_headers: {"X-Tenant" => "acme"})

    assert_equal("acme", config.default_headers["X-Tenant"])
  end

  def test_custom_headers_are_parsed_from_env
    ENV["GROQ_CUSTOM_HEADERS"] = "X-Tenant: acme\n  X-Url :https://example.test:8080 \nnot a header\n: no name\n"

    config = GroqRuby::Configuration.from_env(api_key: "k")

    assert_equal({"X-Tenant" => "acme", "X-Url" => "https://example.test:8080"}, config.custom_headers)
  ensure
    ENV.delete("GROQ_CUSTOM_HEADERS")
  end

  def test_explicit_default_headers_override_env_headers
    ENV["GROQ_CUSTOM_HEADERS"] = "X-Tenant: from-env\nX-Region: eu"

    config = GroqRuby::Configuration.from_env(api_key: "k", default_headers: {"X-Tenant" => "explicit"})

    assert_equal({"X-Tenant" => "explicit", "X-Region" => "eu"}, config.custom_headers)
  ensure
    ENV.delete("GROQ_CUSTOM_HEADERS")
  end

  def test_custom_headers_are_isolated_from_the_callers_hash
    headers = {"X-Tenant" => "acme"}
    config = GroqRuby::Configuration.from_env(api_key: "k", default_headers: headers)

    headers["X-Tenant"] = "changed"

    assert_equal("acme", config.custom_headers["X-Tenant"])
    assert_predicate(config.custom_headers, :frozen?)
  end
end
