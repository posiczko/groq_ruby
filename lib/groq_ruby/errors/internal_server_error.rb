module GroqRuby
  # HTTP 5xx — Groq is unhappy or unreachable from its side.
  class InternalServerError < APIStatusError
  end
end
