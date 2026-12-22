module GroqRuby
  module Models
    # Full response from `client.chat.completions.create` (non-streaming).
    class ChatCompletion < Data.define(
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

      coerce :choices, with: -> (arr) { Array(arr).map { |h| ChatCompletionChoice.from_hash(h) } }
      coerce :usage, with: -> (h) { Usage.from_hash(h) }
    end
  end
end
