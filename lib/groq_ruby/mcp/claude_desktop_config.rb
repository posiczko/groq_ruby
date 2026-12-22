require "json"

module GroqRuby
  module MCP
    # Loads MCP server configurations from the same JSON shape Claude
    # Desktop uses (`claude_desktop_config.json`'s `mcpServers` block) and
    # returns a list of {ServerConfig} ready for {Bridge.new}.
    #
    # Supports `${VAR}` interpolation in `args` and `env` values. Lookup
    # order: the server's own `env` block first, then the process's
    # `ENV`. Unresolved references raise so silent misconfigurations
    # don't ship.
    #
    # @example Load from disk
    #   configs = GroqRuby::MCP::ClaudeDesktopConfig.load("~/Library/Application Support/Claude/claude_desktop_config.json")
    #   bridge = GroqRuby::MCP::Bridge.new(configs)
    #
    # @example Parse an in-memory Hash
    #   configs = GroqRuby::MCP::ClaudeDesktopConfig.parse({
    #     "mcpServers" => {
    #       "spectrum-ferret-staging" => {
    #         "command" => "npx",
    #         "args" => ["-y", "mcp-remote@latest", "https://...", "--header", "Authorization: Bearer ${SF_PAT}"],
    #         "env" => {"SF_PAT" => ENV.fetch("SF_PAT")}
    #       }
    #     }
    #   })
    module ClaudeDesktopConfig
      VAR_PATTERN = /\$\{([A-Z_][A-Z0-9_]*)\}/

      # Load configurations from a JSON file path.
      #
      # @param path [String] file path
      # @return [Array<ServerConfig>]
      # @raise [Errno::ENOENT] if the file is missing
      # @raise [JSON::ParserError] if the file is not valid JSON
      # @raise [ConfigurationError] if the structure is wrong or `${VAR}` references are unresolvable
      def self.load(path)
        parse(JSON.parse(File.read(File.expand_path(path))))
      end

      # Parse configurations from an already-decoded Hash (or a JSON
      # string).
      #
      # @param input [Hash, String]
      # @return [Array<ServerConfig>]
      # @raise [ConfigurationError] on structural errors or unresolved variables
      def self.parse(input)
        hash = input.is_a?(String) ? JSON.parse(input) : input
        servers = hash["mcpServers"] || hash[:mcpServers] || {}
        servers.map { |name, entry| build_server_config(name.to_s, entry) }
      end

      def self.build_server_config(name, entry)
        command = entry["command"] || entry[:command] or
          raise(ConfigurationError, "MCP server #{name.inspect}: missing 'command'")
        raw_args = Array(entry["args"] || entry[:args])
        raw_env = (entry["env"] || entry[:env] || {}).transform_keys(&:to_s)

        ServerConfig.new(
          name: name,
          command: command,
          args: raw_args.map { |arg| expand_vars(arg, raw_env, server: name) },
          env: raw_env.transform_values { |v| expand_vars(v, raw_env, server: name) }
        )
      end

      def self.expand_vars(value, server_env, server:)
        value.to_s.gsub(VAR_PATTERN) do
          var = Regexp.last_match(1)
          server_env[var] ||
            ENV[var] ||
            raise(
              ConfigurationError,
              "MCP server #{server.inspect}: unresolved ${#{var}} (not in env block or process ENV)"
            )
        end
      end

      private_class_method :build_server_config, :expand_vars
    end
  end
end
