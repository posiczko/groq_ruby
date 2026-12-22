module GroqRuby
  # HTTP 401 — invalid or missing API key.
  class AuthenticationError < APIStatusError
  end
end
