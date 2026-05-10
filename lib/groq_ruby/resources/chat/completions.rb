require "dry/schema"

module GroqRuby
  module Resources
    class Chat
      # `client.chat.completions.create(...)` — the workhorse of the API.
      # Supports both buffered and Server-Sent-Events streaming responses.
      #
      # @example Buffered call
      #   resp = client.chat.completions.create(
      #     model: "llama-3.3-70b-versatile",
      #     messages: [{role: "user", content: "Hello"}]
      #   )
      #   resp.choices.first.message.content
      #
      # @example Streaming call (block form)
      #   client.chat.completions.create(
      #     model: "llama-3.3-70b-versatile",
      #     messages: [{role: "user", content: "Hello"}],
      #     stream: true
      #   ) { |chunk| print chunk.choices.first.delta.content }
      class Completions < Base
        PATH = "/openai/v1/chat/completions".freeze

        SCHEMA = Dry::Schema.define do
          required(:model).filled(:string)
          required(:messages).value(:array, min_size?: 1)
          optional(:temperature).filled(:float, gteq?: 0.0, lteq?: 2.0)
          optional(:top_p).filled(:float, gteq?: 0.0, lteq?: 1.0)
          optional(:n).filled(:integer, gt?: 0)
          optional(:max_tokens).filled(:integer, gt?: 0)
          optional(:max_completion_tokens).filled(:integer, gt?: 0)
          optional(:presence_penalty).filled(:float, gteq?: -2.0, lteq?: 2.0)
          optional(:frequency_penalty).filled(:float, gteq?: -2.0, lteq?: 2.0)
          optional(:seed).filled(:integer)
          optional(:stop)
          optional(:stream).filled(:bool)
          optional(:user).maybe(:string)
          optional(:tools).value(:array)
          optional(:tool_choice)
          optional(:response_format).value(:hash)
          optional(:logprobs).filled(:bool)
          optional(:top_logprobs).filled(:integer, gteq?: 0, lteq?: 20)
          optional(:reasoning_effort).filled(:string, included_in?: %w[none default low medium high])
          optional(:reasoning_format).filled(:string, included_in?: %w[hidden raw parsed])
          optional(:service_tier).filled(:string, included_in?: %w[auto on_demand flex performance])
          optional(:parallel_tool_calls).filled(:bool)
          optional(:logit_bias).value(:hash)
          optional(:metadata).value(:hash)
        end

        # @param stream [Boolean] if true, response is streamed via SSE.
        # @param params [Hash] all chat completion parameters supported by
        #   the Groq API. Required: `:model`, `:messages`. Many optional:
        #   `:temperature`, `:top_p`, `:n`, `:max_completion_tokens`, `:stop`,
        #   `:tools`, `:tool_choice`, `:response_format`, `:reasoning_effort`,
        #   `:reasoning_format`, `:service_tier`, `:seed`, `:logit_bias`,
        #   `:metadata`, etc.
        # @yieldparam chunk [GroqRuby::Models::ChatCompletionChunk]
        #   yielded for each event when `stream: true`.
        # @return [GroqRuby::Models::ChatCompletion] when buffered.
        # @return [GroqRuby::Streaming::ChunkStream] when `stream: true`
        #   and no block given. Returns nil when streaming with a block.
        # @raise [ParameterError] when params fail dry-schema validation.
        # @raise [APIStatusError] subclass on 4xx/5xx response.
        # @raise [APIConnectionError] on network failure.
        def create(stream: false, **params, &block)
          body = validate!(SCHEMA, params.merge(stream: stream))
          if stream
            stream_response(body, &block)
          else
            buffered_response(body)
          end
        end

        private

        def buffered_response(body)
          payload = perform(Request.new(method: :post, path: PATH, body: body))
          GroqRuby::Models::ChatCompletion.from_hash(payload)
        end

        def stream_response(body, &block)
          chunks = Streaming::ChunkStream.new(
            transport: transport,
            request: Request.new(method: :post, path: PATH, body: body, headers: {"Accept" => "text/event-stream"}),
            chunk_model: GroqRuby::Models::ChatCompletionChunk
          )
          block ? chunks.each(&block) : chunks
        end
      end
    end
  end
end
