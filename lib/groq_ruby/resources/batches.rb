require "dry/schema"

module GroqRuby
  module Resources
    # `client.batches.*` — async batch processing of chat completions or
    # embeddings against an uploaded JSONL file.
    class Batches < Base
      BASE_PATH = "/openai/v1/batches".freeze

      CREATE_SCHEMA = Dry::Schema.define do
        required(:input_file_id).filled(:string)
        required(:endpoint).filled(:string)
        required(:completion_window).filled(:string)
        optional(:metadata).value(:hash)
      end

      # @param params [Hash] required: `:input_file_id`, `:endpoint`,
      #   `:completion_window` (e.g. `"24h"`). Optional: `:metadata`.
      # @return [GroqRuby::Models::Batch]
      # @raise [ParameterError] on invalid params.
      def create(**params)
        body = validate!(CREATE_SCHEMA, params)
        GroqRuby::Models::Batch.from_hash(perform(Request.new(method: :post, path: BASE_PATH, body: body)))
      end

      # @param batch_id [String]
      # @return [GroqRuby::Models::Batch]
      def retrieve(batch_id)
        GroqRuby::Models::Batch.from_hash(perform(Request.new(method: :get, path: "#{BASE_PATH}/#{batch_id}")))
      end

      # @return [GroqRuby::Models::BatchList]
      def list
        GroqRuby::Models::BatchList.from_hash(perform(Request.new(method: :get, path: BASE_PATH)))
      end

      # @param batch_id [String]
      # @return [GroqRuby::Models::Batch] with `status` advanced toward `cancelled`
      def cancel(batch_id)
        GroqRuby::Models::Batch.from_hash(perform(Request.new(method: :post, path: "#{BASE_PATH}/#{batch_id}/cancel")))
      end
    end
  end
end
