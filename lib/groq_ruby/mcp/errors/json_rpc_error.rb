module GroqRuby
  module MCP
    # Server returned a JSON-RPC error response. Carries the protocol code,
    # message, and any extra `data` payload.
    class JsonRpcError < Error
      # @return [Integer] JSON-RPC error code (-32700..-32000 range)
      attr_reader :code
      # @return [Object, nil] optional error data payload
      attr_reader :data

      # @param code [Integer]
      # @param message [String]
      # @param data [Object, nil]
      def initialize(code:, message:, data: nil)
        @code = code
        @data = data
        super("MCP server error #{code}: #{message}")
      end
    end
  end
end
