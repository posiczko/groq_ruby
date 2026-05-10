module GroqRuby
  # Parent for everything that happens while talking to the Groq API.
  class APIError < Error
    # @return [Object, nil] the originating request when available
    attr_reader :request

    # @param message [String]
    # @param request [Object, nil]
    def initialize(message, request: nil)
      @request = request
      super(message)
    end
  end
end
