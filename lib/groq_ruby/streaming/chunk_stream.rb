require "json"

module GroqRuby
  module Streaming
    # Lazy stream of parsed chat completion chunks. Wraps the transport's
    # SSE delivery with the `[DONE]` sentinel handling that OpenAI-style
    # APIs use, and the JSON decode → model wrap step.
    #
    # Yields {GroqRuby::Models::ChatCompletionChunk} instances. Honours the
    # `[DONE]` terminator by stopping iteration cleanly.
    #
    # @example Iterate via Enumerable
    #   stream = client.chat.completions.create(stream: true, ...)
    #   stream.each { |chunk| print chunk.choices.first.delta.content }
    #
    # @example Pass a block directly
    #   client.chat.completions.create(stream: true, ...) do |chunk|
    #     ...
    #   end
    class ChunkStream
      include Enumerable

      DONE_SENTINEL = "[DONE]".freeze

      # @param transport [Transport]
      # @param request [Request]
      # @param chunk_model [Class] class with a `.from_hash(Hash)` constructor
      def initialize(transport:, request:, chunk_model:)
        @transport = transport
        @request = request
        @chunk_model = chunk_model
      end

      # Iterate through each chunk. When called without a block, returns an
      # Enumerator that lets callers compose with `Enumerable` methods.
      #
      # @yieldparam chunk [GroqRuby::Models::ChatCompletionChunk]
      # @return [Enumerator] when called without a block
      # @return [void] when called with a block
      # @raise [APIError] subclass on non-2xx response or transport failure.
      def each(&block)
        return enum_for(:each) unless block_given?
        parser = EventParser.new
        result = @transport.stream(@request) do |raw_chunk|
          parser.feed(raw_chunk) { |_event, data, _id, _retry| forward_event(data, &block) }
        end
        raise result.failure if result.failure?
      end

      private

      def forward_event(data, &block)
        return if data.nil? || data.empty? || data == DONE_SENTINEL
        block.call(@chunk_model.from_hash(JSON.parse(data)))
      end
    end
  end
end
