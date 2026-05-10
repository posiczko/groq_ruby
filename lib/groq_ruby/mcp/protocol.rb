module GroqRuby
  module MCP
    # Per-version MCP protocol objects. A {Client} delegates version-specific
    # decisions (initialize payload shape, supported capabilities) to one of
    # these so callers can target different MCP spec years against the same
    # transport.
    #
    #     client = GroqRuby::MCP::Client.connect(
    #       config,
    #       protocol: GroqRuby::MCP::Protocol::V2024_11_05.new
    #     )
    #
    # Without an explicit `protocol:`, {Client} uses {.default}.
    module Protocol
      # Look up a protocol class by its wire version string. Returns `nil`
      # if the version is unknown to this client.
      # @param version [String] e.g. `"2024-11-05"`
      # @return [Class, nil]
      def self.for(version)
        registry[version]
      end

      # @return [Object] a fresh instance of the default protocol
      def self.default
        V2024_11_05.new
      end

      # @return [Hash{String => Class}]
      def self.registry
        {
          V2024_11_05::VERSION => V2024_11_05,
          V2025_11_25::VERSION => V2025_11_25
        }
      end
    end
  end
end
