module GroqRuby
  module MCP
    # Pure builders for JSON-RPC 2.0 messages. No IO, no state — call
    # these to produce the Hash you'll hand to a transport.
    module JsonRpc
      VERSION = "2.0".freeze

      # Build a request envelope. Pair `id` with the Hash returned from a
      # subsequent inbound response to correlate.
      #
      # @param id [Integer, String]
      # @param method [String]
      # @param params [Hash, nil]
      # @return [Hash]
      def self.request(id:, method:, params: nil)
        payload = {jsonrpc: VERSION, id: id, method: method}
        payload[:params] = params unless params.nil?
        payload
      end

      # Build a notification envelope (request without id — no response).
      #
      # @param method [String]
      # @param params [Hash, nil]
      # @return [Hash]
      def self.notification(method:, params: nil)
        payload = {jsonrpc: VERSION, method: method}
        payload[:params] = params unless params.nil?
        payload
      end

      # Categorise a parsed inbound message. Returns one of:
      # `:response`, `:notification`, `:request`, `:invalid`.
      #
      # @param message [Hash]
      # @return [Symbol]
      def self.classify(message)
        return :invalid unless message.is_a?(Hash) && message["jsonrpc"] == VERSION
        if message.key?("id") && (message.key?("result") || message.key?("error"))
          :response
        elsif message.key?("method") && !message.key?("id")
          :notification
        elsif message.key?("method") && message.key?("id")
          :request
        else
          :invalid
        end
      end
    end
  end
end
