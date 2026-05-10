module GroqRuby
  module Models
    # Token usage returned with an embedding response.
    class EmbeddingUsage < Data.define(:prompt_tokens, :total_tokens)
      extend ModelFactory
    end
  end
end
