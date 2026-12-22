require "securerandom"

module GroqRuby
  # Encodes a list of fields into a multipart/form-data body. Used by the
  # file upload endpoints (audio transcription/translation, files.create).
  # Single-purpose — builds the body and content-type header. Does no IO.
  #
  # @example
  #   parts = [
  #     Multipart::Part.new("model", "whisper-large-v3"),
  #     Multipart::Part.file("file", io: file_io, filename: "audio.mp3", content_type: "audio/mpeg")
  #   ]
  #   multipart = Multipart.new(parts)
  #   request_body = multipart.body
  #   header_value = multipart.content_type
  class Multipart
    # A single field inside a multipart payload.
    Part = Data.define(:name, :value, :filename, :content_type) do
      # Build a plain text field.
      # @param name [String]
      # @param value [#to_s]
      # @return [Part]
      def self.text(name, value)
        new(name: name, value: value.to_s, filename: nil, content_type: nil)
      end

      # Build a file upload field.
      # @param name [String]
      # @param io [#read] readable IO whose `#read` returns the bytes.
      # @param filename [String]
      # @param content_type [String]
      # @return [Part]
      def self.file(name, io:, filename:, content_type: "application/octet-stream")
        new(name: name, value: io, filename: filename, content_type: content_type)
      end

      # @return [Boolean] true if this part is a file upload (has a filename)
      def file?
        !filename.nil?
      end
    end

    # @return [String] the random boundary string used to separate parts
    attr_reader :boundary

    # @param parts [Array<Part>] the fields to encode
    # @param boundary [String] override the auto-generated boundary
    def initialize(parts, boundary: SecureRandom.hex(16))
      @parts = parts
      @boundary = boundary
    end

    # @return [String] the encoded multipart body, suitable for `Net::HTTP::Post#body=`
    def body
      buffer = +""
      @parts.each { |p| buffer << encode_part(p) }
      buffer << "--#{@boundary}--\r\n"
      buffer
    end

    # @return [String] the value to use for the `Content-Type` header
    def content_type
      "multipart/form-data; boundary=#{@boundary}"
    end

    private

    def encode_part(part)
      header = "--#{@boundary}\r\n"
      header <<
        if part.file?
          "Content-Disposition: form-data; name=\"#{part.name}\"; filename=\"#{part.filename}\"\r\n" +
            "Content-Type: #{part.content_type}\r\n\r\n"
        else
          "Content-Disposition: form-data; name=\"#{part.name}\"\r\n\r\n"
        end
      header << read_value(part.value)
      header << "\r\n"
    end

    def read_value(value)
      value.respond_to?(:read) ? value.read : value.to_s
    end
  end
end
