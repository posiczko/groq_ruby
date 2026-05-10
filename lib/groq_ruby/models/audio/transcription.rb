module GroqRuby
  module Models
    # Result of `client.audio.transcriptions.create`. The shape varies with
    # `response_format` (`json`, `verbose_json`, etc.); we expose both the
    # primary `text` field and the full payload for richer formats.
    class Transcription < Data.define(:text, :language, :duration, :segments, :words, :x_groq)
      extend ModelFactory
    end
  end
end
