module GroqRuby
  module Models
    # Token + timing usage breakdown returned with chat completions.
    class Usage < Data.define(
      :prompt_tokens,
      :completion_tokens,
      :total_tokens,
      :prompt_time,
      :completion_time,
      :total_time,
      :queue_time
    )
      extend ModelFactory
    end
  end
end
