module GroqRuby
  module MCP
    # An MCP prompt template advertised by a server's `prompts/list`
    # response. Prompts are typically surfaced to *users* as a picker
    # rather than handed to the LLM directly — the user fills in the
    # arguments and the server returns ready-to-send messages via
    # `prompts/get`.
    class Prompt < Data.define(:name, :description, :arguments)
      # @param hash [Hash, nil]
      # @return [Prompt, nil]
      def self.from_hash(hash)
        return nil if hash.nil?
        new(
          name: hash["name"] || hash[:name],
          description: hash["description"] || hash[:description],
          arguments: Array(hash["arguments"] || hash[:arguments])
        )
      end
    end
  end
end
