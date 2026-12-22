module GroqRuby
  module Models
    # Wrapper for a `batches.list` response.
    class BatchList < Data.define(:data, :object, :first_id, :last_id, :has_more)
      extend ModelFactory

      coerce :data, with: -> (arr) { Array(arr).map { |h| Batch.from_hash(h) } }
    end
  end
end
