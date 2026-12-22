require "dry/schema"

module GroqRuby
  module Resources
    class Audio
      # `client.audio.translations.create(...)` — translates speech in any
      # supported language into English text.
      class Translations < Base
        PATH = "/openai/v1/audio/translations".freeze

        SCHEMA = Dry::Schema.define do
          required(:model).filled(:string)
          optional(:prompt).filled(:string)
          optional(:response_format).filled(:string, included_in?: %w[json text srt verbose_json vtt])
          optional(:temperature).filled(:float, gteq?: 0.0, lteq?: 1.0)
        end

        # @param file [IO, nil] readable IO or nil if `url:` is given.
        # @param filename [String, nil] filename for the multipart upload.
        # @param url [String, nil] URL the API can fetch instead of an upload.
        # @param params [Hash] required: `:model`. Optional: `:prompt`,
        #   `:response_format`, `:temperature`.
        # @return [GroqRuby::Models::Translation]
        # @raise [ParameterError] when neither `file:` nor `url:` is given,
        #   or when other params fail validation.
        def create(file: nil, filename: nil, url: nil, **params)
          raise ParameterError, {file: ["either file or url is required"]} if file.nil? && url.nil?
          body = validate!(SCHEMA, params)
          multipart = build_multipart(file: file, filename: filename, url: url, body: body)
          request = Request.new(method: :post, path: PATH, body: multipart.body, content_type: multipart.content_type)
          GroqRuby::Models::Translation.from_hash(perform(request))
        end

        private

        def build_multipart(file:, filename:, url:, body:)
          parts = body.map { |k, v| Multipart::Part.text(k.to_s, v) }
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
      end
    end
  end
end
