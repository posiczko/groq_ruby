module GroqRubyTest
  # In-memory test double for {GroqRuby::MCP::Transport}. Records every
  # outbound message and lets tests inject inbound messages. The injected
  # message is dispatched on a real background thread so the Client's
  # synchronous request/response loop sees the same concurrency as the
  # real stdio transport.
  class FakeMcpTransport
    include GroqRuby::MCP::Transport

    attr_reader :sent

    def initialize
      @sent = []
      @on_message = nil
      @stopped = false
      @auto_responder = nil
    end

    def send_message(message)
      @sent << message
      @auto_responder&.call(message, self)
    end

    def on_message(&block)
      @on_message = block
    end

    def stop
      @stopped = true
    end

    def stopped?
      @stopped
    end

    # Inject an inbound message as if the server had sent it. Dispatched
    # on a background thread to mirror the real transport.
    def inject(message)
      Thread.new { @on_message&.call(message) }
    end

    # Register a callback that runs when the Client sends a message.
    # Useful for auto-responding (e.g. immediately reply to "initialize").
    # @yieldparam outbound [Hash] the JSON-RPC envelope just sent
    # @yieldparam transport [self]
    def on_send(&block)
      @auto_responder = block
    end
  end
end
