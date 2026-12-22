require "json"

module GroqRuby
  module MCP
    # High-level MCP client. Wraps a {Transport} and exposes the
    # operations a Groq agent typically needs: handshake, list tools,
    # invoke tools, list/read resources.
    #
    # Synchronous on the outside (every public method blocks until the
    # server responds or times out), thread-safe on the inside (the
    # transport's reader thread fulfils a per-id Queue).
    #
    # @example
    #   client = GroqRuby::MCP::Client.connect(server_config)
    #   tools = client.tools_list
    #   result = client.tools_call(name: "read_file", arguments: {path: "/tmp/x"})
    #   client.stop
    class Client
      DEFAULT_REQUEST_TIMEOUT = 30.0

      # Connect to a server and complete the initialize handshake. The
      # transport is chosen by config type — {ServerConfig} → stdio,
      # {HttpServerConfig} → HTTP Streamable. Caller must call {#stop}
      # when done.
      #
      # @param config [ServerConfig, HttpServerConfig]
      # @param request_timeout [Numeric] seconds to wait for any single response
      # @param protocol [Object, nil] protocol object selecting an MCP spec
      #   year. If `nil`, a sensible default is picked from the config type
      #   (stdio → 2024-11-05, HTTP → 2025-11-25).
      # @return [Client]
      def self.connect(config, request_timeout: DEFAULT_REQUEST_TIMEOUT, protocol: nil)
        protocol ||= default_protocol_for(config)
        transport = build_transport(config, protocol)
        new(transport, request_timeout: request_timeout, protocol: protocol).tap(&:initialize_session)
      end

      # @api private
      def self.build_transport(config, protocol)
        case config
        when HttpServerConfig
          Transports::HttpStreamable.start(config, protocol_version: protocol.version)
        else
          Transports::Stdio.spawn(config)
        end
      end

      # @api private
      def self.default_protocol_for(config)
        case config
        when HttpServerConfig
          Protocol::V2025_11_25.new
        else
          Protocol::V2024_11_05.new
        end
      end

      # @return [String, nil] the server-reported name, populated after handshake
      attr_reader :server_name
      # @return [String, nil] the server-reported version, populated after handshake
      attr_reader :server_version
      # @return [Hash] the server's advertised capabilities
      attr_reader :server_capabilities
      # @return [Object] the protocol object in use
      attr_reader :protocol

      # @param transport [Transport]
      # @param request_timeout [Numeric]
      # @param protocol [Object] protocol object selecting an MCP spec year
      def initialize(transport, request_timeout: DEFAULT_REQUEST_TIMEOUT, protocol: Protocol.default)
        @transport = transport
        @request_timeout = request_timeout
        @protocol = protocol
        @next_id = 0
        @id_mutex = Mutex.new
        @pending = {}
        @pending_mutex = Mutex.new
        @transport.on_message { |msg| handle_message(msg) }
      end

      # Run the JSON-RPC `initialize` handshake. Called automatically by
      # {.connect}; safe to call again to re-handshake.
      # @return [Hash] the server's response payload
      def initialize_session
        result = request(
          "initialize",
          @protocol.initialize_params(
            client_info: {name: "groq_ruby", version: GroqRuby::VERSION}
          )
        )
        info = result["serverInfo"] || {}
        @server_name = info["name"]
        @server_version = info["version"]
        @server_capabilities = result["capabilities"] || {}
        notify("notifications/initialized")
        result
      end

      # @return [Array<Tool>] every tool advertised by the server
      def tools_list
        result = request("tools/list", {})
        Array(result["tools"]).map { |h| Tool.from_hash(h) }
      end

      # Invoke a tool on the server.
      # @param name [String]
      # @param arguments [Hash]
      # @return [Hash] the server's tool-call result (may include `isError`)
      def tools_call(name:, arguments: {})
        request("tools/call", {name: name, arguments: arguments})
      end

      # @return [Array<Resource>] every resource advertised by the server
      def resources_list
        result = request("resources/list", {})
        Array(result["resources"]).map { |h| Resource.from_hash(h) }
      end

      # Read a resource by URI.
      # @param uri [String]
      # @return [Hash] `contents` array as returned by the server
      def resources_read(uri)
        request("resources/read", {uri: uri})
      end

      # @return [Array<Prompt>] every prompt template advertised by the server
      def prompts_list
        result = request("prompts/list", {})
        Array(result["prompts"]).map { |h| Prompt.from_hash(h) }
      end

      # Render a prompt template by name with the given arguments.
      # @param name [String]
      # @param arguments [Hash]
      # @return [Hash] `messages` array as returned by the server
      def prompts_get(name, arguments = {})
        request("prompts/get", {name: name, arguments: arguments})
      end

      # Returns true when the handshake reported that the server
      # advertises the given capability (`"tools"`, `"resources"`,
      # `"prompts"`). Useful for probing which Bridge features to enable.
      # @param capability [String]
      # @return [Boolean]
      def supports?(capability)
        @server_capabilities&.key?(capability) || false
      end

      # Close the underlying transport. Idempotent.
      def stop
        @transport.stop
      end

      private

      def request(method, params)
        id = next_id
        queue = Queue.new
        @pending_mutex.synchronize { @pending[id] = queue }
        @transport.send_message(JsonRpc.request(id: id, method: method, params: params))
        await_response(id, queue)
      ensure
        @pending_mutex.synchronize { @pending.delete(id) }
      end

      def await_response(id, queue)
        message = queue.pop(timeout: @request_timeout)
        raise TimeoutError, "MCP request #{id} (#{@server_name || "server"}) timed out" if message.nil?
        if (err = message["error"])
          raise JsonRpcError.new(code: err["code"], message: err["message"], data: err["data"])
        end

        message["result"] || {}
      end

      def notify(method, params = {})
        @transport.send_message(JsonRpc.notification(method: method, params: params))
      end

      def handle_message(message)
        case JsonRpc.classify(message)
        when :response
          deliver_response(message)
        when :notification
          handle_notification(message)
          # Server-initiated requests and invalid frames are ignored in v1.
        end
      end

      def deliver_response(message)
        queue = @pending_mutex.synchronize { @pending[message["id"]] }
        queue&.push(message)
      end

      def handle_notification(_message)
        # v1: no client-side notification handlers. Future: dispatch to
        # registered callbacks for `notifications/tools/list_changed` etc.
      end

      def next_id
        @id_mutex.synchronize { @next_id += 1 }
      end
    end
  end
end
