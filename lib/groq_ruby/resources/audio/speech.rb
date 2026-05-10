require "dry/schema"

module GroqRuby
  module Resources
    class Audio
      # `client.audio.speech.create(...)` — text-to-speech. Returns the
      # raw audio bytes (caller decides where to write them).
      class Speech < Base
        PATH = "/openai/v1/audio/speech".freeze

        SCHEMA = Dry::Schema.define do
          required(:input).filled(:string)
          required(:model).filled(:string)
          required(:voice).filled(:string)
          optional(:response_format).filled(:string, included_in?: %w[flac mp3 mulaw ogg wav])
          optional(:sample_rate).filled(:integer, included_in?: [8000, 16000, 22050, 24000, 32000, 44100, 48000])
          optional(:speed).filled(:float)
        end

        # @param params [Hash] required: `:input` (text), `:model`, `:voice`.
        #   Optional: `:response_format` (`"flac"` | `"mp3"` | `"mulaw"` |
        #   `"ogg"` | `"wav"`), `:sample_rate`, `:speed`.
        # @return [String] raw audio bytes — write with `File.binwrite`.
        # @raise [ParameterError] on invalid params.
        def create(**params)
          body = validate!(SCHEMA, params)
          perform(Request.new(method: :post, path: PATH, body: body), accept: :binary)
        end
      end
    end
  end
end
