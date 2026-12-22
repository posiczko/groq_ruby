module GroqRuby
  # HTTP 429 — too many requests; back off and retry.
  class RateLimitError < APIStatusError
  end
end
