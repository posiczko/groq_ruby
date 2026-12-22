module GroqRuby
  # HTTP 404 — referenced resource (model, file, batch) does not exist.
  class NotFoundError < APIStatusError
  end
end
