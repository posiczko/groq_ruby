require "event_stream_parser"

module GroqRuby
  module Streaming
    # Thin adapter over the upstream `event_stream_parser` gem. Feeds raw
    # response chunks in and yields parsed `(event, data, id, retry)`
    # tuples. Single-purpose: it owns the SSE parser state and nothing else.
    class EventParser
      def initialize
        @parser = ::EventStreamParser::Parser.new
      end

      # Feed a raw chunk from the HTTP response. Yields each parsed event.
      # @yieldparam event [String, nil]
      # @yieldparam data [String]
      # @yieldparam id [String, nil]
      # @yieldparam reconnect_time [Integer, nil]
      def feed(chunk, &block)
        @parser.feed(chunk, &block)
      end
    end
  end
end
