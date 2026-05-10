module GroqRuby
  module Models
    # Delta payload yielded inside a streaming chat completion chunk.
    class ChatCompletionDelta < Data.define(:role, :content, :tool_calls, :function_call, :refusal, :reasoning)
      extend ModelFactory
    end
  end
end
