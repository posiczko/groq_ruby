require "uri"

module GroqRuby
  # Immutable per-client configuration. Built once when the {Client} is
  # constructed; never mutated afterwards. No global state — each client
  # carries its own configuration, so multi-tenant code can hold multiple
  # clients without leakage.
  #
  # @example Build from environment
  #   config = GroqRuby::Configuration.from_env
  #
  # @example Explicit construction
  #   config = GroqRuby::Configuration.from_env(api_key: "...", base_url: "https://api.groq.com")
  class Configuration < Data.define(:api_key, :base_url, :open_timeout, :read_timeout, :user_agent, :custom_headers)
    DEFAULT_BASE_URL = "https://api.groq.com".freeze
    DEFAULT_OPEN_TIMEOUT = 10.0
    DEFAULT_READ_TIMEOUT = 60.0
    DEFAULT_USER_AGENT = "groq_ruby/#{GroqRuby::VERSION} (ruby; net-http)".freeze

    # Build a configuration from environment variables, with overrides.
    # Reads `GROQ_API_KEY`, `GROQ_BASE_URL` and `GROQ_CUSTOM_HEADERS`.
    #
    # @param api_key [String, nil] explicit key (falls back to `GROQ_API_KEY`)
    # @param base_url [String, nil] explicit base URL (falls back to `GROQ_BASE_URL`)
    # @param open_timeout [Numeric, nil] connect-phase timeout in seconds
    # @param read_timeout [Numeric, nil] socket-read timeout in seconds
    # @param user_agent [String, nil] override the default User-Agent header
    # @param default_headers [Hash{String => String}, nil] extra headers for
    #   every request; merged over those in `GROQ_CUSTOM_HEADERS`
    # @return [Configuration]
    # @raise [ConfigurationError] if no api_key is provided or in env.
    def self.from_env(
      api_key: nil,
      base_url: nil,
      open_timeout: nil,
      read_timeout: nil,
      user_agent: nil,
      default_headers: nil
    )
      new(
        api_key: api_key || ENV["GROQ_API_KEY"],
        base_url: base_url || ENV["GROQ_BASE_URL"] || DEFAULT_BASE_URL,
        open_timeout: open_timeout || DEFAULT_OPEN_TIMEOUT,
        read_timeout: read_timeout || DEFAULT_READ_TIMEOUT,
        user_agent: user_agent || DEFAULT_USER_AGENT,
        custom_headers: parse_headers(ENV["GROQ_CUSTOM_HEADERS"]).merge(default_headers || {})
      )
    end

    # Parse newline-separated `Name: value` pairs. Lines without a colon or
    # without a name are skipped.
    def self.parse_headers(text)
      text
        .to_s
        .each_line
        .filter_map { |line|
          name, separator, value = line.partition(":").map(&:strip)
          [name, value] unless separator.empty? || name.empty?
        }
        .to_h
    end

    private_class_method :parse_headers

    def initialize(
      api_key:,
      base_url: DEFAULT_BASE_URL,
      open_timeout: DEFAULT_OPEN_TIMEOUT,
      read_timeout: DEFAULT_READ_TIMEOUT,
      user_agent: DEFAULT_USER_AGENT,
      custom_headers: {}
    )
      raise ConfigurationError, "api_key is required (or set GROQ_API_KEY)" if api_key.nil? || api_key.empty?
      super(api_key:, base_url:, open_timeout:, read_timeout:, user_agent:, custom_headers: custom_headers.dup.freeze)
    end

    # The parsed base URI used to build per-request URIs.
    # @return [URI::Generic]
    def base_uri
      @base_uri ||= URI.parse(base_url)
    end

    # Default headers attached to every request. Custom headers come last so
    # they can replace the built-in ones, `Authorization` included.
    # @return [Hash{String => String}]
    def default_headers
      {
        "Authorization" => "Bearer #{api_key}",
        "User-Agent" => user_agent,
        "Accept" => "application/json"
      }.merge(custom_headers)
    end
  end
end
