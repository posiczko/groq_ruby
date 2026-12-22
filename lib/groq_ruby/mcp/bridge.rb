require "json"

module GroqRuby
  module MCP
    # Glues one or more MCP servers into a Groq chat completion. Connects
    # to each server, builds the OpenAI-style `tools:` array the model
    # expects, and routes each `tool_calls[*]` from the model back to the
    # owning MCP server.
    #
    # Bridge surfaces three MCP capabilities:
    #
    # - **Tools** — every server-advertised tool becomes a Groq function
    #   tool, namespaced as `<server>__<tool>`. The LLM calls these
    #   exactly like any other function tool; {#call} routes the call to
    #   the owning server.
    # - **Resources** — for every server that advertises resources,
    #   Bridge injects a synthetic `<server>__read_resource(uri)` tool
    #   into {#tools} so the LLM can fetch resource content on demand.
    #   {#resources} returns the full inventory if you want to surface
    #   it (e.g. in a system-prompt catalogue).
    # - **Prompts** — {#prompts} returns the list of prompt templates
    #   advertised by each server. Prompts are typically surfaced to a
    #   user (a picker in your UI), not the LLM directly. {#get_prompt}
    #   renders one with arguments.
    #
    # Optional capabilities are probed gracefully — a server that
    # responds with `-32601 method not found` to `resources/list` simply
    # contributes no resources.
    #
    # @example Wire a filesystem MCP server into chat.completions
    #   fs = GroqRuby::MCP::ServerConfig.new(name: "fs", command: "...")
    #   bridge = GroqRuby::MCP::Bridge.new([fs])
    #   begin
    #     response = groq.chat.completions.create(
    #       model: "llama-3.3-70b-versatile",
    #       messages: messages,
    #       tools: bridge.tools
    #     )
    #     tool_call = response.choices.first.message.tool_calls&.first
    #     result = bridge.call(tool_call["function"]["name"], tool_call["function"]["arguments"]) if tool_call
    #   ensure
    #     bridge.stop
    #   end
    class Bridge
      NAME_SEPARATOR = "__".freeze
      READ_RESOURCE_SUFFIX = "read_resource".freeze

      # @param configs [Array<ServerConfig>]
      # @param request_timeout [Numeric] forwarded to each {Client}
      def initialize(configs, request_timeout: Client::DEFAULT_REQUEST_TIMEOUT)
        @clients = configs.map { |c| Client.connect(c, request_timeout: request_timeout) }
        @tool_index = build_tool_index
        @resource_index = build_resource_index
        @prompt_index = build_prompt_index
      end

      # Tool definitions for `chat.completions.create(tools:)`. Includes
      # every advertised MCP tool plus, for each server with resources,
      # a synthetic `<server>__read_resource(uri)` tool so the LLM can
      # fetch resource content on demand.
      #
      # @return [Array<Hash>]
      def tools
        @tool_index.values.map { |entry| as_groq_tool(entry) } + synthetic_resource_tools
      end

      # @return [Array<String>] every namespaced tool name {#tools} surfaces
      def tool_names
        tools.map { |t| t[:function][:name] }
      end

      # Flat inventory of every resource discovered across all servers.
      #
      # @return [Array<Hash>] each entry has keys `:server`, `:resource` (a {Resource})
      def resources
        @resource_index.values.map { |entry| {server: entry[:server_name], resource: entry[:resource]} }
      end

      # Flat inventory of every prompt template discovered across all servers.
      #
      # @return [Array<Hash>] each entry has keys `:server`, `:namespaced_name`, `:prompt`
      def prompts
        @prompt_index.map do |namespaced, entry|
          {server: entry[:server_name], namespaced_name: namespaced, prompt: entry[:prompt]}
        end
      end

      # Dispatch a tool call from a Groq response to the owning MCP server.
      # Recognises the synthetic `<server>__read_resource` tool and routes
      # to {#read_resource} instead.
      #
      # @param namespaced_name [String]
      # @param arguments [Hash, String] parsed Hash or the JSON string Groq returns
      # @return [Hash] the MCP server's tool-call result
      # @raise [UnknownToolError] if no connected server advertises this tool
      def call(namespaced_name, arguments)
        parsed_args = parse_args(arguments)
        if (server_name = match_synthetic_resource_tool(namespaced_name))
          uri = parsed_args["uri"] || parsed_args[:uri]
          read_resource(uri, server: server_name)
        else
          dispatch_tool_call(namespaced_name, parsed_args)
        end
      end

      # Read a resource by URI. When more than one server advertises the
      # same URI, pass `server:` to disambiguate.
      #
      # @param uri [String]
      # @param server [String, nil] explicit server name
      # @return [Hash] the server's `resources/read` result
      # @raise [UnknownToolError] if no server owns the URI
      def read_resource(uri, server: nil)
        candidates = @resource_index.values.select { |e| e[:resource].uri == uri }
        candidates = candidates.select { |e| e[:server_name] == server } if server
        entry = candidates.first or raise(UnknownToolError, "no MCP resource for uri #{uri.inspect}")
        entry[:client].resources_read(uri)
      end

      # Render a prompt template. The name is the namespaced
      # `<server>__<prompt>` form returned by {#prompts}.
      #
      # @param namespaced_name [String]
      # @param arguments [Hash]
      # @return [Hash] the server's `prompts/get` result (`messages` array)
      # @raise [UnknownToolError] if the prompt isn't known
      def get_prompt(namespaced_name, arguments = {})
        entry = @prompt_index[namespaced_name] or
          raise(UnknownToolError, "no MCP prompt named #{namespaced_name.inspect}")
        entry[:client].prompts_get(entry[:prompt].name, arguments)
      end

      # Stop every underlying MCP server. Idempotent.
      def stop
        @clients.each(&:stop)
      end

      private

      def build_tool_index
        @clients.each_with_object({}) do |client, acc|
          server_name = name_for(client)
          tools_for(client).each do |tool|
            acc["#{server_name}#{NAME_SEPARATOR}#{tool.name}"] = {client: client, tool: tool, server_name: server_name}
          end
        end
      end

      def build_resource_index
        @clients.each_with_object({}) do |client, acc|
          server_name = name_for(client)
          resources_for(client).each do |resource|
            key = "#{server_name}#{NAME_SEPARATOR}#{resource.uri}"
            acc[key] = {client: client, resource: resource, server_name: server_name}
          end
        end
      end

      def build_prompt_index
        @clients.each_with_object({}) do |client, acc|
          server_name = name_for(client)
          prompts_for(client).each do |prompt|
            acc["#{server_name}#{NAME_SEPARATOR}#{prompt.name}"] = {
              client: client,
              prompt: prompt,
              server_name: server_name
            }
          end
        end
      end

      def tools_for(client)
        client.tools_list
      rescue JsonRpcError
        []
      end

      def resources_for(client)
        client.resources_list
      rescue JsonRpcError
        []
      end

      def prompts_for(client)
        client.prompts_list
      rescue JsonRpcError
        []
      end

      def synthetic_resource_tools
        servers_with_resources.map do |server_name|
          {
            type: "function",
            function: {
              name: "#{server_name}#{NAME_SEPARATOR}#{READ_RESOURCE_SUFFIX}",
              description: "Read the contents of a resource hosted by the '#{server_name}' MCP server. The 'uri' argument must be one of the URIs from bridge.resources.",
              parameters: {
                "type" => "object",
                "properties" => {"uri" => {"type" => "string", "description" => "Resource URI to read"}},
                "required" => ["uri"]
              }
            }
          }
        end
      end

      def servers_with_resources
        @resource_index.values.map { |e| e[:server_name] }.uniq
      end

      def match_synthetic_resource_tool(name)
        suffix = "#{NAME_SEPARATOR}#{READ_RESOURCE_SUFFIX}"
        return nil unless name.end_with?(suffix)
        server_name = name.delete_suffix(suffix)
        servers_with_resources.include?(server_name) ? server_name : nil
      end

      def dispatch_tool_call(namespaced_name, parsed_args)
        entry = @tool_index[namespaced_name] or raise(UnknownToolError, "no MCP tool named #{namespaced_name.inspect}")
        entry[:client].tools_call(name: entry[:tool].name, arguments: parsed_args)
      end

      def parse_args(arguments)
        return {} if arguments.nil?
        arguments.is_a?(String) ? JSON.parse(arguments) : arguments
      end

      def as_groq_tool(entry)
        {
          type: "function",
          function: {
            name: "#{entry[:server_name]}#{NAME_SEPARATOR}#{entry[:tool].name}",
            description: entry[:tool].description,
            parameters: entry[:tool].input_schema
          }
        }
      end

      def name_for(client)
        client.server_name || "server#{client.object_id}"
      end
    end
  end
end
