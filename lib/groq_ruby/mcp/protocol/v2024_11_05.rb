module GroqRuby
  module MCP
    module Protocol
      # MCP protocol version 2024-11-05 — the original public release.
      # Stdio transport only; no tasks, no elicitation, no _meta fields.
      #
      # Class name underscores deliberately mirror the wire format.
      class V2024_11_05 # rubocop:disable Naming/ClassAndModuleCamelCase
        VERSION = "2024-11-05".freeze

        # @return [String] the protocol version this object speaks
        def version
          VERSION
        end

        # Build the `params` payload for the JSON-RPC `initialize` request.
        # @param client_info [Hash] `{name:, version:}` describing the client
        # @return [Hash]
        def initialize_params(client_info:)
          {
            protocolVersion: VERSION,
            capabilities: {},
            clientInfo: client_info
          }
        end
      end
    end
  end
end
