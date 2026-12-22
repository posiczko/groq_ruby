module GroqRuby
  module MCP
    # Server died, response never arrived, or shutdown could not be reached
    # in the configured budget.
    class TimeoutError < Error
    end
  end
end
