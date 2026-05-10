module GroqRuby
  # Raised when a request fails dry-schema validation before being sent.
  class ParameterError < Error
    # @return [Hash] dry-schema error messages, keyed by parameter name
    attr_reader :messages

    # @param messages [Hash]
    def initialize(messages)
      @messages = messages
      super("invalid parameters: #{messages.inspect}")
    end
  end
end
