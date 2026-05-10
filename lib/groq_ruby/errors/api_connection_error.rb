module GroqRuby
  # Network failed before a response was received (DNS, refused, reset...).
  class APIConnectionError < APIError
    def initialize(message = "Connection error.", request: nil)
      super
    end
  end
end
