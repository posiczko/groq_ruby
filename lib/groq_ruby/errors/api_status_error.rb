module GroqRuby
  # 4xx/5xx response. Carries status, headers, and the parsed body.
  class APIStatusError < APIError
    # @return [Integer] HTTP status code
    attr_reader :status
    # @return [Hash{String => String}] response headers
    attr_reader :headers
    # @return [Hash, String, nil] decoded JSON body or raw String
    attr_reader :body

    # @param message [String]
    # @param status [Integer]
    # @param headers [Hash{String => String}]
    # @param body [Hash, String, nil]
    # @param request [Object, nil]
    def initialize(message, status:, headers: {}, body: nil, request: nil)
      @status = status
      @headers = headers
      @body = body
      super(message, request: request)
    end
  end
end
