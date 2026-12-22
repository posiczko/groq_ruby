module GroqRuby
  module MCP
    # Raised by {Bridge} when a tool call references a tool that no
    # connected server advertised.
    class UnknownToolError < Error
    end
  end
end
