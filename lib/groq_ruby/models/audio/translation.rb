module GroqRuby
  module Models
    # Result of `client.audio.translations.create`.
    class Translation < Data.define(:text, :language, :duration, :segments, :x_groq)
      extend ModelFactory
    end
  end
end
