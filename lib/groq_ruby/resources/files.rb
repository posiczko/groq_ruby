require "dry/schema"

module GroqRuby
  module Resources
    # `client.files.*` — upload, list, fetch, and delete files used by the
    # batch endpoints.
    class Files < Base
      BASE_PATH = "/openai/v1/files".freeze

      CREATE_SCHEMA = Dry::Schema.define do
        required(:purpose).filled(:string, included_in?: %w[batch])
      end

      # Upload a JSONL file to be referenced from a batch job.
      #
      # @param file [IO, File] readable IO whose `#read` returns the bytes.
      # @param filename [String] name to send with the multipart upload.
      # @param purpose [String] currently always `"batch"`.
      # @return [GroqRuby::Models::FileObject]
      # @raise [ParameterError] when `purpose` is not `"batch"`.
      def create(file:, filename:, purpose:)
        validate!(CREATE_SCHEMA, {purpose: purpose})
        multipart = Multipart.new(
          [
            Multipart::Part.text("purpose", purpose),
            Multipart::Part.file("file", io: file, filename: filename, content_type: "application/jsonl")
          ]
        )
        request = Request.new(
          method: :post,
          path: BASE_PATH,
          body: multipart.body,
          content_type: multipart.content_type
        )
        GroqRuby::Models::FileObject.from_hash(perform(request))
      end

      # @return [GroqRuby::Models::FileList]
      def list
        GroqRuby::Models::FileList.from_hash(perform(Request.new(method: :get, path: BASE_PATH)))
      end

      # @param file_id [String]
      # @return [GroqRuby::Models::FileObject]
      def info(file_id)
        GroqRuby::Models::FileObject.from_hash(perform(Request.new(method: :get, path: "#{BASE_PATH}/#{file_id}")))
      end

      # @param file_id [String]
      # @return [String] the raw bytes of the file
      def content(file_id)
        perform(Request.new(method: :get, path: "#{BASE_PATH}/#{file_id}/content"), accept: :binary)
      end

      # @param file_id [String]
      # @return [GroqRuby::Models::FileDeleted]
      def delete(file_id)
        GroqRuby::Models::FileDeleted.from_hash(perform(Request.new(method: :delete, path: "#{BASE_PATH}/#{file_id}")))
      end
    end
  end
end
