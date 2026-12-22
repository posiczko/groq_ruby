module GroqRuby
  module Models
    # Full response from `client.embeddings.create`.
    class CreateEmbeddingResponse < Data.define(:data, :model, :object, :usage)
      extend ModelFactory

      coerce :data, with: -> (arr) { Array(arr).map { |h| Embedding.from_hash(h) } }
      coerce :usage, with: -> (h) { EmbeddingUsage.from_hash(h) }
    end
  end
end
