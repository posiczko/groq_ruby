module GroqRuby
  # User-facing entry point. Holds the immutable {Configuration} and a
  # single {Transport} instance, and lazily constructs each resource on
  # demand. Mirrors the layout of the python SDK's `Groq` class:
  #
  #   client.chat.completions.create(...)
  #   client.embeddings.create(...)
  #   client.audio.transcriptions.create(...)
  #   client.models.list
  #   client.files.create(...)
  #   client.batches.create(...)
  #
  # @example Build from environment
  #   client = GroqRuby::Client.new
  #
  # @example Explicit configuration
  #   client = GroqRuby::Client.new(api_key: "gsk_…", base_url: "https://api.groq.com")
  class Client
    # @return [Configuration] the immutable configuration this client was built with
    attr_reader :configuration

    # @param api_key [String, nil] explicit key (falls back to `GROQ_API_KEY`)
    # @param base_url [String, nil] explicit base URL (falls back to `GROQ_BASE_URL`)
    # @param open_timeout [Numeric, nil] connect-phase timeout in seconds
    # @param read_timeout [Numeric, nil] socket-read timeout in seconds
    # @param user_agent [String, nil] override the default User-Agent header
    # @param default_headers [Hash{String => String}, nil] extra headers for
    #   every request; merged over those in `GROQ_CUSTOM_HEADERS`
    # @raise [ConfigurationError] if no api_key is found
    def initialize(
      api_key: nil,
      base_url: nil,
      open_timeout: nil,
      read_timeout: nil,
      user_agent: nil,
      default_headers: nil
    )
      @configuration = Configuration.from_env(
        api_key: api_key,
        base_url: base_url,
        open_timeout: open_timeout,
        read_timeout: read_timeout,
        user_agent: user_agent,
        default_headers: default_headers
      )
      @transport = Transport.new(@configuration)
    end

    # @return [Resources::Chat] entry point for `client.chat.completions.create(...)`
    def chat
      @chat ||= Resources::Chat.new(@transport)
    end

    # @return [Resources::Embeddings] entry point for `client.embeddings.create(...)`
    def embeddings
      @embeddings ||= Resources::Embeddings.new(@transport)
    end

    # @return [Resources::Audio] entry point for `.speech`, `.transcriptions`, `.translations`
    def audio
      @audio ||= Resources::Audio.new(@transport)
    end

    # @return [Resources::Models] entry point for `.list`, `.retrieve`, `.delete`
    def models
      @models ||= Resources::Models.new(@transport)
    end

    # @return [Resources::Files] entry point for `.create`, `.list`, `.info`, `.content`, `.delete`
    def files
      @files ||= Resources::Files.new(@transport)
    end

    # @return [Resources::Batches] entry point for `.create`, `.retrieve`, `.list`, `.cancel`
    def batches
      @batches ||= Resources::Batches.new(@transport)
    end
  end
end
