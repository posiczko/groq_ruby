module GroqRuby
  module MCP
    # Interface every MCP transport must satisfy. Synchronous send,
    # asynchronous receive via a single registered callback. Implementations
    # own their own background reader thread/loop.
    #
    # @abstract
    module Transport
      # @param message [Hash] JSON-RPC envelope to deliver to the server
      # @return [void]
      def send_message(message)
        raise NotImplementedError
      end

      # Register the callback invoked for every inbound message.
      # Replaces any previous callback. Called from the transport's
      # reader thread, so callbacks must be thread-safe.
      #
      # @yieldparam message [Hash] decoded JSON-RPC envelope
      # @return [void]
      def on_message(&block)
        raise NotImplementedError
      end

      # Tear down the connection. Idempotent.
      # @return [void]
      def stop
        raise NotImplementedError
      end
    end
  end
end
