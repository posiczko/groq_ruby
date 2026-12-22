module GroqRuby
  # HTTP 403 — the API key cannot perform this action.
  class PermissionDeniedError < APIStatusError
  end
end
