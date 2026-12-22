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
          optional(:reasoning_effort).maybe(:string, included_in?: %w[none default low medium high])
          optional(:reasoning_format).filled(:string, included_in?: %w[hidden raw parsed])
          optional(:service_tier).filled(:string, included_in?: %w[auto on_demand flex performance])
          optional(:parallel_tool_calls).filled(:bool)
          optional(:logit_bias).value(:hash)
          optional(:metadata).value(:hash)
          optional(:include_reasoning).maybe(:bool)
          optional(:citation_options).maybe(:string, included_in?: %w[enabled disabled])
          optional(:documents).maybe(:array)
          optional(:search_settings).maybe(:hash)
          optional(:compound_custom).maybe(:hash)
          optional(:disable_tool_validation).filled(:bool)
          optional(:store).maybe(:bool)
          # Deprecated upstream, still accepted: use `search_settings`,
          # `tools` and `tool_choice` instead.
          optional(:include_domains).maybe(:array)
          optional(:exclude_domains).maybe(:array)
          optional(:functions).maybe(:array)
          optional(:function_call)
        end

        # @param stream [Boolean] if true, response is streamed via SSE.
        # @param params [Hash] all chat completion parameters supported by
        #   the Groq API. Required: `:model`, `:messages`. Many optional:
        #   `:temperature`, `:top_p`, `:n`, `:max_completion_tokens`, `:stop`,
        #   `:tools`, `:tool_choice`, `:response_format`, `:reasoning_effort`,
        #   `:reasoning_format`, `:service_tier`, `:seed`, `:logit_bias`,
        #   `:metadata`, `:include_reasoning` (mutually exclusive with
        #   `:reasoning_format`), `:citation_options`, `:documents`,
        #   `:search_settings`, `:compound_custom`,
        #   `:disable_tool_validation`, `:store`.
        #
        #   `:reasoning_effort` values depend on the model: qwen3 models take
        #   `"none"` to disable reasoning, and `"default"` or nil for the model
        #   default; qwen/qwen3.8-27b also takes `"low"`, `"medium"` and
        #   `"high"`; the openai/gpt-oss models take `"low"`, `"medium"`
        #   (their default) or `"high"`.
        # @yieldparam chunk [GroqRuby::Models::ChatCompletionChunk]
        #   yielded for each event when `stream: true`.
        # @return [GroqRuby::Models::ChatCompletion] when buffered.
        # @return [GroqRuby::Streaming::ChunkStream] when `stream: true`
        #   and no block given. Returns nil when streaming with a block.
        # @raise [ParameterError] when params fail dry-schema validation.
        # @raise [APIStatusError] subclass on 4xx/5xx response.
        # @raise [APIConnectionError] on network failure.
        # @raise [APIError] when the API reports an error mid-stream.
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
