module GroqRuby
  # Connection or read timed out.
  class APITimeoutError < APIConnectionError
    def initialize(message = "Request timed out.", request: nil)
      super
    end
  end
end
