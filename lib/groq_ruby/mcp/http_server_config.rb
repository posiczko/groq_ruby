module GroqRuby
  module MCP
    # Description of an MCP server reachable over HTTP Streamable transport.
    # Sibling of {ServerConfig} (which describes a stdio-launched server).
    # Immutable — build one per server, then pass to {Client.connect} or
    # {Bridge.new}.
    #
    # @example A remote MCP server with bearer auth
    #   HttpServerConfig.new(
    #     name: "spectrumferret",
    #     url: "https://mcp-staging.spectrumferret.com/mcp",
    #     headers: {"Authorization" => "Bearer #{ENV['SF_TOKEN']}"}
    #   )
    class HttpServerConfig < Data.define(:name, :url, :headers)
      # @param name [String] short identifier used to namespace tools in {Bridge}
      # @param url [String] full URL of the MCP endpoint (single endpoint —
      #   the transport POSTs JSON-RPC and may receive SSE responses)
      # @param headers [Hash{String => String}] extra HTTP headers added to
      #   every request (e.g. authorization)
      def initialize(name:, url:, headers: {})
        super
      end
    end
  end
end
