module GroqRuby
  module Models
    # An assistant message inside a {ChatCompletion} choice.
    class ChatCompletionMessage < Data.define(
      :role,
      :content,
      :tool_calls,
      :function_call,
      :refusal,
      :reasoning
    )
      extend ModelFactory
    end
  end
end
