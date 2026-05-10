module GroqRuby
  module Models
    # Acknowledgement for a successful model deletion.
    class ModelDeleted < Data.define(:id, :object, :deleted)
      extend ModelFactory
    end
  end
end
