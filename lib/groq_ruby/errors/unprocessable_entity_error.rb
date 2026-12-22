module GroqRuby
  # HTTP 422 — well-formed request but semantically invalid.
  class UnprocessableEntityError < APIStatusError
  end
end
