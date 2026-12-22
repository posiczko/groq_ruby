require "net/http"
require "uri"
require "json"

module GroqRuby
  module MCP
    module Transports
      # HTTP Streamable transport (the post-stdio transport defined by the
      # MCP spec from 2025-03-26 onward and required by 2025-11-25).
      #
      # Single endpoint URL. Each outbound JSON-RPC frame is a `POST` whose
      # response is either `application/json` (one frame) or
      # `text/event-stream` (one or more frames followed by stream close).
      # Notifications/responses get back a 202 with no body.
      #
      # `Mcp-Session-Id` is captured from the response to `initialize` and
      # echoed on every subsequent request. `MCP-Protocol-Version` goes on
      # every request.
      #
      # @example
      #   config = HttpServerConfig.new(name: "x", url: "https://example/mcp")
      #   transport = Transports::HttpStreamable.start(config, protocol_version: "2025-11-25")
      #   transport.on_message { |msg| ... }
      #   transport.send_message({jsonrpc: "2.0", id: 1, method: "tools/list"})
      #
      # PR 2 limitation: there is no long-lived `GET` SSE channel for
      # server-initiated notifications. Server-initiated traffic that
      # arrives interleaved on a `POST` SSE response is dispatched, but
      # standalone notifications (e.g. `notifications/tools/list_changed`
      # with no in-flight request) are not yet received. Adding the GET
      # stream is part of the tasks-API follow-up.
      class HttpStreamable
        include Transport

        DEFAULT_OPEN_TIMEOUT = 10
        DEFAULT_READ_TIMEOUT = 60

        # Construct and return a transport ready to {#send_message}. The
        # underlying HTTP connection is not opened until the first send;
        # this is a pure constructor by another name.
        # @param config [HttpServerConfig]
        # @param protocol_version [String] e.g. `"2025-11-25"`
        # @return [HttpStreamable]
        def self.start(config, protocol_version:)
          new(config, protocol_version: protocol_version)
        end

        # @return [String] protocol version sent in the `MCP-Protocol-Version`
        #   header. Mutable so {Client} can update it after negotiation.
        attr_accessor :protocol_version

        # @return [String, nil] session id captured from the initialize
        #   response, or `nil` if the server is stateless
        attr_reader :session_id

        # @param config [HttpServerConfig]
        # @param protocol_version [String]
        # @param open_timeout [Numeric]
        # @param read_timeout [Numeric]
        def initialize(
          config,
          protocol_version:,
          open_timeout: DEFAULT_OPEN_TIMEOUT,
          read_timeout: DEFAULT_READ_TIMEOUT
        )
          @config = config
          @protocol_version = protocol_version
          @open_timeout = open_timeout
          @read_timeout = read_timeout
          @uri = URI.parse(config.url)
          @on_message = nil
          @session_id = nil
          @session_mutex = Mutex.new
          @threads = []
          @threads_mutex = Mutex.new
          @stopped = false
        end

        def send_message(message)
          return if @stopped
          thread = Thread.new { post(message) }
          @threads_mutex.synchronize { @threads << thread }
          nil
        end

        def on_message(&block)
          @on_message = block
        end

        def stop
          return if @stopped
          @stopped = true
          drain_threads
          delete_session if @session_id
        end

        private

        # Wait for in-flight POSTs to finish so we don't leave straggler
        # threads making HTTP requests after the caller thinks we've shut
        # down (especially important in tests, where stale threads pollute
        # the next test's expectations).
        def drain_threads
          threads = @threads_mutex.synchronize { @threads.dup }
          threads.each { |t| t.join(@read_timeout) }
        end

        def post(message)
          req = build_request(Net::HTTP::Post, body: JSON.generate(message))
          with_http do |http|
            http.request(req) do |resp|
              capture_session_id(resp)
              handle_response(resp, message)
            end
          end

        rescue => e
          surface_request_failure(message, e)
        end

        def delete_session
          req = build_request(Net::HTTP::Delete)
          with_http { |http| http.request(req) }
        rescue
          # Session termination is best-effort; the server will GC stale
          # sessions on its own.
        end

        def with_http(&block)
          http = Net::HTTP.new(@uri.host, @uri.port)
          http.use_ssl = (@uri.scheme == "https")
          http.open_timeout = @open_timeout
          http.read_timeout = @read_timeout
          http.start(&block)
        end

        def build_request(klass, body: nil)
          req = klass.new(@uri.request_uri)
          apply_headers(req)
          if body
            req.body = body
            req["Content-Type"] = "application/json"
          end

          req
        end

        def apply_headers(req)
          req["Accept"] = "application/json, text/event-stream"
          req["MCP-Protocol-Version"] = @protocol_version
          if (sid = current_session_id)
            req["Mcp-Session-Id"] = sid
          end

          @config.headers.each { |k, v| req[k] = v }
        end

        def current_session_id
          @session_mutex.synchronize { @session_id }
        end

        def capture_session_id(resp)
          value = resp["Mcp-Session-Id"] || resp["mcp-session-id"]
          return if value.nil? || value.empty?
          @session_mutex.synchronize { @session_id = value }
        end

        def handle_response(resp, request_message)
          status = resp.code.to_i
          case status
          when 200
            dispatch_body(resp)
          when 202
            nil
          else
            surface_request_failure(
              request_message,
              TransportError.new("HTTP #{status} from MCP server #{@config.name.inspect}")
            )
          end
        end

        def dispatch_body(resp)
          ctype = resp["Content-Type"].to_s
          if ctype.include?("text/event-stream")
            dispatch_sse(resp)
          else
            dispatch_json_body(resp)
          end
        end

        def dispatch_json_body(resp)
          body = read_body(resp)
          return if body.nil? || body.empty?
          message = JSON.parse(body)
          @on_message&.call(message)
        rescue JSON::ParserError
          # Malformed; nothing actionable. Drop.
        end

        def dispatch_sse(resp)
          parser = Streaming::EventParser.new
          buffer = +""
          resp.read_body { |chunk| buffer << chunk }
          parser.feed(buffer) do |_event, data, _id, _retry|
            next if data.nil? || data.empty?
            begin
              @on_message&.call(JSON.parse(data))
            rescue JSON::ParserError
              # Skip malformed event payloads.
            end
          end
        end

        def read_body(resp)
          # Net::HTTP block form requires read_body; outside the block the
          # body would be auto-loaded.
          chunks = +""
          resp.read_body { |c| chunks << c }
          chunks
        end

        def surface_request_failure(request_message, error)
          id = request_message[:id] || request_message["id"]
          return unless id && @on_message
          @on_message.call(
            {
              "jsonrpc" => "2.0",
              "id" => id,
              "error" => {"code" => -32000, "message" => error.message}
            }
          )
        end
      end
    end
  end
end
