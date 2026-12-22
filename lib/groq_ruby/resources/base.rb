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
      # dry-schema drops keys it doesn't know, so those are rejected here
      # rather than silently left out of the request.
      def validate!(schema, params)
        result = schema.call(params)
        errors = result.errors.to_h.merge(unknown_param_errors(schema, params))
        raise ParameterError, errors if errors.any?
        result.to_h
      end

      # Top-level keys only: nested hashes (messages, tools, ...) are passed
      # through for the API to judge.
      def unknown_param_errors(schema, params)
        known = schema.key_map.map { |key| key.name.to_sym }
        (params.keys - known).to_h { |name| [name, ["is not a supported parameter"]] }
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
