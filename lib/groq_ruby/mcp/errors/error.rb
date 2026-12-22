module GroqRuby
  module MCP
    # Base for every MCP-layer failure. Inherits from {GroqRuby::Error} so
    # callers can rescue the whole gem with a single class.
    class Error < GroqRuby::Error
    end
  end
end
