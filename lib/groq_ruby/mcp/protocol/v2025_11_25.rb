module GroqRuby
  module MCP
    module Protocol
      # MCP protocol version 2025-11-25 — "The Task Master".
      # HTTP/HTTPS transport only (no stdio). Adds tasks API, structured
      # output, _meta fields, elicitation, OAuth 2.1 — the tasks methods
      # land in a follow-up; this stub exposes only what the HTTP transport
      # needs (the version string for the `MCP-Protocol-Version` header
      # and the `protocolVersion` field in `initialize`).
      #
      # Class name underscores deliberately mirror the wire format.
      class V2025_11_25 # rubocop:disable Naming/ClassAndModuleCamelCase
        VERSION = "2025-11-25".freeze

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
