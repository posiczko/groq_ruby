module GroqRuby
  module Models
    # Wrapper for a `models.list` response.
    class ModelList < Data.define(:data, :object)
      extend ModelFactory

      coerce :data, with: -> (arr) { Array(arr).map { |h| Model.from_hash(h) } }
    end
  end
end
