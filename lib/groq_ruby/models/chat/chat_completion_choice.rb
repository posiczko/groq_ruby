module GroqRuby
  module Models
    # A single completion choice in a {ChatCompletion} response.
    class ChatCompletionChoice < Data.define(:index, :message, :finish_reason, :logprobs)
      extend ModelFactory

      coerce :message, with: -> (h) { ChatCompletionMessage.from_hash(h) }
    end
  end
end
