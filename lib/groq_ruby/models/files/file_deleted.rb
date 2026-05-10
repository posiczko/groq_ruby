module GroqRuby
  module Models
    # Acknowledgement for a successful file deletion.
    class FileDeleted < Data.define(:id, :object, :deleted)
      extend ModelFactory
    end
  end
end
