module GroqRuby
  module Models
    # Wrapper for a `files.list` response.
    class FileList < Data.define(:data, :object)
      extend ModelFactory

      coerce :data, with: -> (arr) { Array(arr).map { |h| FileObject.from_hash(h) } }
    end
  end
end
