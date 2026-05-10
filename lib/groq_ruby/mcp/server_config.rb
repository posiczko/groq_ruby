module GroqRuby
  module MCP
    # Description of an MCP server to connect to via stdio. Immutable —
    # build one per server, then pass to {Client.connect} or {Bridge.new}.
    #
    # @example Filesystem server
    #   ServerConfig.new(
    #     name: "fs",
    #     command: "npx",
    #     args: ["-y", "@modelcontextprotocol/server-filesystem", "/Users/me/docs"]
    #   )
    class ServerConfig < Data.define(:name, :command, :args, :env)
      # @param name [String] short identifier used to namespace tools in {Bridge}
      # @param command [String] executable to spawn (looked up in PATH)
      # @param args [Array<String>] arguments passed to the executable
      # @param env [Hash{String => String}] extra environment variables for the child process
      def initialize(name:, command:, args: [], env: {})
        super
      end
    end
  end
end
