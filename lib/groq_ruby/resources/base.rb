module GroqRuby
  module Resources
    # Common scaffolding shared by every resource: holds the transport and
    # exposes a small set of helpers for building requests and surfacing
    # validation/transport errors.
    class Base
      def initialize(transport)
        @transport = transport
      end

      private

      attr_reader :transport

      # Run a dry-schema against caller params; raise {ParameterError} on
      # failure so callers get a single, well-typed error to rescue.
      def validate!(schema, params)
        result = schema.call(params)
        raise ParameterError, result.errors.to_h if result.failure?
        result.to_h
      end

      # Send a buffered request and surface either the parsed body Hash or
      # the raw String (for binary endpoints). Re-raises the {APIError}
      # carried by a Failure result so resources stay raise-on-error.
      def perform(request, accept: :json)
        result = @transport.call(request, accept: accept)
        raise result.failure if result.failure?
        result.value!.body
      end
    end
  end
end
