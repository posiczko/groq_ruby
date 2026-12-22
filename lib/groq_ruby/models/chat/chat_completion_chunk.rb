module GroqRuby
  module Models
    # A single Server-Sent Event yielded while streaming a chat completion.
    class ChatCompletionChunk < Data.define(
      :id,
      :object,
      :created,
      :model,
      :choices,
      :usage,
      :system_fingerprint,
      :x_groq
    )
      extend ModelFactory

      coerce :choices, with: -> (arr) { Array(arr).map { |h| ChatCompletionChunkChoice.from_hash(h) } }
      coerce :usage, with: -> (h) { h && Usage.from_hash(h) }
    end
  end
end
