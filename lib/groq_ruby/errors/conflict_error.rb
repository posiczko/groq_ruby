module GroqRuby
  # HTTP 409 — request conflicts with the current resource state.
  class ConflictError < APIStatusError
  end
end
