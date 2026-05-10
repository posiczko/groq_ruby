module GroqRuby
  # Maps an HTTP status code + parsed body to the matching {APIStatusError}
  # subclass. Single-purpose: status in, exception instance out.
  class ErrorMapper
    STATUS_CLASSES = {
      400 => BadRequestError,
      401 => AuthenticationError,
      403 => PermissionDeniedError,
      404 => NotFoundError,
      409 => ConflictError,
      422 => UnprocessableEntityError,
      429 => RateLimitError
    }.freeze

    # @param status [Integer] HTTP status code
    # @param headers [Hash] response headers
    # @param body [Object, nil] decoded JSON body (Hash) or raw String
    # @return [APIStatusError]
    def self.call(status:, headers:, body:)
      klass = resolve_class(status)
      message = extract_message(body) || "Groq API returned status #{status}"
      klass.new(message, status: status, headers: headers, body: body)
    end

    def self.resolve_class(status)
      STATUS_CLASSES[status] || ((status >= 500) ? InternalServerError : APIStatusError)
    end

    def self.extract_message(body)
      return nil unless body.is_a?(Hash)
      err = body["error"] || body[:error]
      err.is_a?(Hash) ? (err["message"] || err[:message]) : err
    end

    private_class_method :resolve_class, :extract_message
  end
end
