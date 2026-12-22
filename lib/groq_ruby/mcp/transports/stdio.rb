require "open3"
require "json"

module GroqRuby
  module MCP
    module Transports
      # Stdio transport — spawns the configured executable, talks
      # newline-delimited JSON over its stdin/stdout, drains stderr to
      # /dev/null. A background reader thread fans inbound messages out
      # to the callback registered via {#on_message}.
      #
      # @example
      #   transport = Stdio.spawn(ServerConfig.new(name: "fs", command: "..."))
      #   transport.on_message { |msg| puts msg.inspect }
      #   transport.send_message({jsonrpc: "2.0", id: 1, method: "ping"})
      #   ...
      #   transport.stop
      class Stdio
        include Transport

        # Build and start a Stdio transport for the given server config.
        # @param config [ServerConfig]
        # @return [Stdio] a started transport ready to {#send_message}
        # @raise [TransportError] if the child process cannot be spawned
        def self.spawn(config)
          new(config).tap(&:start)
        end

        # @param config [ServerConfig]
        def initialize(config)
          @config = config
          @on_message = nil
          @write_mutex = Mutex.new
          @stopped = false
        end

        # Spawn the child process and start the reader thread.
        # @return [self]
        def start
          @stdin, @stdout, @stderr, @wait_thr = Open3.popen3(@config.env, @config.command, *@config.args)
          @stderr_thread = Thread.new { drain(@stderr) }
          @reader_thread = Thread.new { read_loop }
          self
        rescue SystemCallError => e
          raise TransportError, "could not spawn MCP server #{@config.name.inspect}: #{e.message}"
        end

        def send_message(message)
          line = JSON.generate(message)
          @write_mutex.synchronize do
            @stdin.puts(line)
            @stdin.flush
          end

        rescue IOError, Errno::EPIPE => e
          raise TransportError, "stdin closed for MCP server #{@config.name.inspect}: #{e.message}"
        end

        def on_message(&block)
          @on_message = block
        end

        def stop
          return if @stopped
          @stopped = true
          @reader_thread&.kill
          @stderr_thread&.kill
          [@stdin, @stdout, @stderr].each { |io| io&.close }
          @wait_thr&.kill if @wait_thr&.alive?
        end

        private

        def read_loop
          while (line = @stdout.gets)
            stripped = line.strip
            next if stripped.empty?
            dispatch(stripped)
          end

        rescue IOError
          # Pipe closed — normal during shutdown.
        end

        def dispatch(line)
          message = JSON.parse(line)
          @on_message&.call(message)
        rescue JSON::ParserError
          # Malformed line from server; surface as a synthetic protocol
          # error so the Client can decide what to do.
          @on_message&.call({"jsonrpc" => "2.0", "_invalid" => line})
        end

        def drain(io)
          io.each_line { |_| }
        rescue IOError
          # Closed during shutdown — fine.
        end
      end
    end
  end
end
