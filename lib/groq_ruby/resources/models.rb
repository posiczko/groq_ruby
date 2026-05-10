module GroqRuby
  module Resources
    # `client.models.list / retrieve / delete`.
    #
    # @example List
    #   client.models.list.data.each { |m| puts m.id }
    #
    # @example Retrieve
    #   client.models.retrieve("llama-3.3-70b-versatile")
    class Models < Base
      BASE_PATH = "/openai/v1/models".freeze

      # @return [GroqRuby::Models::ModelList]
      def list
        payload = perform(Request.new(method: :get, path: BASE_PATH))
        GroqRuby::Models::ModelList.from_hash(payload)
      end

      # @param model_id [String]
      # @return [GroqRuby::Models::Model]
      # @raise [NotFoundError] if no such model exists for this account
      def retrieve(model_id)
        payload = perform(Request.new(method: :get, path: "#{BASE_PATH}/#{model_id}"))
        GroqRuby::Models::Model.from_hash(payload)
      end

      # @param model_id [String]
      # @return [GroqRuby::Models::ModelDeleted]
      def delete(model_id)
        payload = perform(Request.new(method: :delete, path: "#{BASE_PATH}/#{model_id}"))
        GroqRuby::Models::ModelDeleted.from_hash(payload)
      end
    end
  end
end
