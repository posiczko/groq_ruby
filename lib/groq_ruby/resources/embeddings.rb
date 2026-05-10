require "dry/schema"

module GroqRuby
  module Resources
    # `client.embeddings.create(...)` — turns text into vectors.
    class Embeddings < Base
      PATH = "/openai/v1/embeddings".freeze

      SCHEMA = Dry::Schema.define do
        required(:model).filled(:string)
        required(:input)
        optional(:encoding_format).filled(:string, included_in?: %w[float base64])
        optional(:user).maybe(:string)
      end

      # @param params [Hash] required: `:model`, `:input` (String or Array of Strings).
      #   Optional: `:encoding_format` (`"float"` | `"base64"`), `:user`.
      # @return [GroqRuby::Models::CreateEmbeddingResponse]
      # @raise [ParameterError] when params fail validation.
      # @raise [APIStatusError] subclass on 4xx/5xx response.
      def create(**params)
        body = validate!(SCHEMA, params)
        payload = perform(Request.new(method: :post, path: PATH, body: body))
        GroqRuby::Models::CreateEmbeddingResponse.from_hash(payload)
      end
    end
  end
end
