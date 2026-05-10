module GroqRuby
  module MCP
    # An MCP resource advertised by a server's `resources/list` response.
    class Resource < Data.define(:uri, :name, :description, :mime_type)
      # MCP uses `mimeType` (camelCase); we expose `mime_type`.
      def self.from_hash(hash)
        return nil if hash.nil?
        new(
          uri: hash["uri"] || hash[:uri],
          name: hash["name"] || hash[:name],
          description: hash["description"] || hash[:description],
          mime_type: hash["mimeType"] || hash[:mimeType] || hash["mime_type"] || hash[:mime_type]
        )
      end
    end
  end
end
