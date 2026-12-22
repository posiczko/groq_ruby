require "dry/schema"

module GroqRuby
  module Resources
    class Audio
      # `client.audio.transcriptions.create(...)` — speech to text. Either
      # an in-memory `file:` IO or a remote `url:` must be supplied.
      class Transcriptions < Base
        PATH = "/openai/v1/audio/transcriptions".freeze

        SCHEMA = Dry::Schema.define do
          required(:model).filled(:string)
          optional(:language).filled(:string)
          optional(:prompt).filled(:string)
          optional(:response_format).filled(:string, included_in?: %w[json text srt verbose_json vtt])
          optional(:temperature).filled(:float, gteq?: 0.0, lteq?: 1.0)
          optional(:timestamp_granularities).value(:array)
        end

        # @param file [IO, nil] readable IO or nil if `url:` is given.
        # @param filename [String, nil] filename for the multipart upload.
        # @param url [String, nil] URL the API can fetch instead of an upload.
        # @param params [Hash] required: `:model`. Optional: `:language`,
        #   `:prompt`, `:response_format`, `:temperature`,
        #   `:timestamp_granularities`.
        # @return [GroqRuby::Models::Transcription]
        # @raise [ParameterError] when neither `file:` nor `url:` is given,
        #   or when other params fail validation.
        def create(file: nil, filename: nil, url: nil, **params)
          raise ParameterError, {file: ["either file or url is required"]} if file.nil? && url.nil?
          body = validate!(SCHEMA, params)
          multipart = build_multipart(file: file, filename: filename, url: url, body: body)
          request = Request.new(method: :post, path: PATH, body: multipart.body, content_type: multipart.content_type)
          GroqRuby::Models::Transcription.from_hash(perform(request))
        end

        private

        def build_multipart(file:, filename:, url:, body:)
          parts = body.flat_map { |name, value| text_parts(name, value) }
          parts << Multipart::Part.text("url", url) if url
          if file
            parts <<
              Multipart::Part.file(
                "file",
                io: file,
                filename: filename || "audio",
                content_type: "application/octet-stream"
              )
          end

          Multipart.new(parts)
        end

        # Arrays become one `name[]` field per element, the encoding the API
        # expects for `timestamp_granularities`.
        def text_parts(name, value)
          if value.is_a?(Array)
            value.map { |element| Multipart::Part.text("#{name}[]", element) }
          else
            [Multipart::Part.text(name.to_s, value)]
          end
        end
      end
    end
  end
end
