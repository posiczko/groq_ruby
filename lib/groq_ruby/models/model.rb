module GroqRuby
  module Models
    # Metadata for a single Groq model.
    class Model < Data.define(
      :id,
      :object,
      :created,
      :owned_by,
      :active,
      :context_window,
      :public_apps,
      :max_completion_tokens
    )
      extend ModelFactory
    end
  end
end
