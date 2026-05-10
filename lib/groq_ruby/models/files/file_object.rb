module GroqRuby
  module Models
    # Metadata for a single file uploaded to Groq.
    class FileObject < Data.define(:id, :object, :bytes, :created_at, :filename, :purpose)
      extend ModelFactory
    end
  end
end
