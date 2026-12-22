module GroqRuby
  # Raised when the API returned an unexpected payload (e.g. non-JSON body
  # for a JSON endpoint) and we cannot map it onto a response model.
  class APIResponseError < APIError
  end
end
