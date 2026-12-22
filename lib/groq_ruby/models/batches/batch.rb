module GroqRuby
  module Models
    # A single batch job descriptor returned by the batches endpoints.
    class Batch < Data.define(
      :id,
      :object,
      :endpoint,
      :errors,
      :input_file_id,
      :completion_window,
      :status,
      :output_file_id,
      :error_file_id,
      :created_at,
      :in_progress_at,
      :expires_at,
      :finalizing_at,
      :completed_at,
      :failed_at,
      :expired_at,
      :cancelling_at,
      :cancelled_at,
      :request_counts,
      :metadata
    )
      extend ModelFactory

      coerce :request_counts, with: -> (h) { h && BatchRequestCounts.from_hash(h) }
    end
  end
end
