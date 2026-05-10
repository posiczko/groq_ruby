module GroqRuby
  module Resources
    # Namespace for the chat sub-resources (only `completions` for now).
    # Mirrors `client.chat.completions.create(...)` from the python SDK.
    class Chat
      def initialize(transport)
        @transport = transport
      end

      # @return [Chat::Completions]
      def completions
        @completions ||= Chat::Completions.new(@transport)
      end
    end
  end
end
