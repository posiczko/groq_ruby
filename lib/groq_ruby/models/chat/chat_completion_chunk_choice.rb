module GroqRuby
  module Models
    # One choice inside a streaming chunk.
    class ChatCompletionChunkChoice < Data.define(:index, :delta, :finish_reason, :logprobs)
      extend ModelFactory

      coerce :delta, with: -> (h) { ChatCompletionDelta.from_hash(h) }
    end
  end
end
