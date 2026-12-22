require "test_helper"

class TestErrorMapper < Minitest::Test
  def test_maps_400_to_bad_request
    error = GroqRuby::ErrorMapper.call(status: 400, headers: {}, body: nil)

    assert_kind_of(GroqRuby::BadRequestError, error)
    assert_equal(400, error.status)
  end

  def test_maps_401_to_authentication
    error = GroqRuby::ErrorMapper.call(status: 401, headers: {}, body: nil)

    assert_kind_of(GroqRuby::AuthenticationError, error)
  end

  def test_maps_429_to_rate_limit
    error = GroqRuby::ErrorMapper.call(status: 429, headers: {}, body: nil)

    assert_kind_of(GroqRuby::RateLimitError, error)
  end

  def test_maps_500_range_to_internal_server
    error = GroqRuby::ErrorMapper.call(status: 503, headers: {}, body: nil)

    assert_kind_of(GroqRuby::InternalServerError, error)
  end

  def test_extracts_message_from_body
    body = {"error" => {"message" => "model not found"}}
    error = GroqRuby::ErrorMapper.call(status: 404, headers: {}, body: body)

    assert_equal("model not found", error.message)
  end

  def test_falls_back_to_status_message_when_body_lacks_error
    error = GroqRuby::ErrorMapper.call(status: 418, headers: {}, body: {"unrelated" => true})

    assert_equal("Groq API returned status 418", error.message)
  end
end
