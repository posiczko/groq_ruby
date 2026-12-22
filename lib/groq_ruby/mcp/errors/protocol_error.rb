module GroqRuby
  module MCP
    # Server sent us bytes that don't parse as JSON-RPC, or are missing a
    # required field.
    class ProtocolError < Error
    end
  end
end
