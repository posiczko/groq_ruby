require "zeitwerk"

loader = Zeitwerk::Loader.for_gem
# Acronyms that can't be derived from the default snake_case → CamelCase
# inflection. Each maps a basename (without `.rb`) to its constant.
loader.inflector.inflect(
  "mcp" => "MCP",
  "api_error" => "APIError",
  "api_connection_error" => "APIConnectionError",
  "api_timeout_error" => "APITimeoutError",
  "api_status_error" => "APIStatusError",
  "api_response_error" => "APIResponseError",
  "v2024_11_05" => "V2024_11_05",
  "v2025_11_25" => "V2025_11_25"
)
# Collapse organizational sub-directories so files inside them define
# constants in the parent namespace. Public API stays flat — callers
# write `GroqRuby::AuthenticationError`, not `GroqRuby::Errors::Auth…`.
loader.collapse("#{__dir__}/groq_ruby/errors")
loader.collapse("#{__dir__}/groq_ruby/mcp/errors")
loader.collapse("#{__dir__}/groq_ruby/models/chat")
loader.collapse("#{__dir__}/groq_ruby/models/audio")
loader.collapse("#{__dir__}/groq_ruby/models/embeddings")
loader.collapse("#{__dir__}/groq_ruby/models/files")
loader.collapse("#{__dir__}/groq_ruby/models/batches")
loader.setup

# Idiomatic Ruby client for the Groq API. See {GroqRuby::Client} for the
# main entry point and the `examples/` directory for end-to-end snippets.
module GroqRuby
  # Convenience constructor — `GroqRuby.client` reads configuration from
  # the `GROQ_API_KEY` and `GROQ_BASE_URL` env vars by default.
  #
  # @return [Client]
  def self.client(**opts)
    Client.new(**opts)
  end
end
