module GroqRuby
  module Models
    # Per-batch request count summary.
    class BatchRequestCounts < Data.define(:total, :completed, :failed)
      extend ModelFactory
    end
  end
end
