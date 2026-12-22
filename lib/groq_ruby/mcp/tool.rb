module GroqRuby
  module MCP
    # An MCP tool advertised by a server's `tools/list` response.
    # The `input_schema` is a JSON Schema describing the tool's arguments.
    class Tool < Data.define(:name, :description, :input_schema)
      extend Models::ModelFactory

      coerce :input_schema, with: -> (v) { v || {} }

      # Override the factory to map MCP's camelCase `inputSchema` field to
      # our snake_case attribute.
      def self.from_hash(hash)
        return nil if hash.nil?
        new(
          name: hash["name"] || hash[:name],
          description: hash["description"] || hash[:description],
          input_schema: hash["inputSchema"] || hash[:inputSchema] || hash["input_schema"] || hash[:input_schema] || {}
        )
      end
    end
  end
end
