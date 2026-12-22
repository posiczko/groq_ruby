module GroqRuby
  # Parent for everything that happens while talking to the Groq API.
  class APIError < Error
    # @return [Object, nil] the originating request when available
    attr_reader :request
    # @return [Hash, String, nil] the error payload sent by the API, if any
    attr_reader :body

    # @param message [String]
    # @param request [Object, nil]
    # @param body [Hash, String, nil]
    def initialize(message, request: nil, body: nil)
      @request = request
      @body = body
      super(message)
    end
  end
end
