require "net/http"
require "json"
require "uri"
require "dry/monads"

module GroqRuby
  # The single HTTP client used by every resource. Wraps Net::HTTP and
  # exposes two operations: a buffered {#call} for ordinary requests and a
  # streaming {#stream} for SSE (chat completions with `stream: true`).
  #
  # Both methods return a Result. Internal control flow uses Do notation
  # so the happy path stays linear; transport-level failures are wrapped in
  # the appropriate {APIError} subclass.
  #
  # Resources call `.value!` to surface the parsed response (raising on
  # failure), preserving parity with the Python client's exception model.
  class Transport
    include Dry::Monads[:result, :do]

    JSON_CONTENT_TYPE = "application/json"

    # @param configuration [Configuration]
    def initialize(configuration)
      @config = configuration
    end

    # Execute a buffered request.
    #
    # @param request [Request]
    # @param accept [Symbol] :json (decode body as JSON) or :binary (return raw String)
    # @return [Dry::Monads::Result<Response, APIError>]
    def call(request, accept: :json)
      raw = yield execute(request)
      response = yield decode(raw, accept)
      yield validate(response)
      Success(response)
    end

    # Execute a streaming request, yielding each raw chunk to the block.
    # The HTTP response is opened in chunked mode; the body is never
    # buffered in full. Validates the status before streaming begins;
    # error responses are read in full so the body can be parsed and
    # surfaced via the mapped exception.
    #
    # @yieldparam chunk [String]
    # @return [Dry::Monads::Result<Response, APIError>]
    def stream(request, &on_chunk)
      uri = build_uri(request)
      http = build_http(uri)
      net_request = build_net_request(request, uri)

      with_translated_errors do
        outcome = nil
        http.start do |conn|
          conn.request(net_request) do |raw|
            outcome = stream_response(raw, &on_chunk)
          end
        end

        outcome
      end
    end

    private

    def execute(request)
      uri = build_uri(request)
      http = build_http(uri)
      net_request = build_net_request(request, uri)

      with_translated_errors do
        Success(http.start { |conn| conn.request(net_request) })
      end
    end

    def with_translated_errors
      yield
    rescue Net::OpenTimeout, Net::ReadTimeout => e
      Failure(APITimeoutError.new(e.message))
    rescue SocketError, Errno::ECONNREFUSED, Errno::ECONNRESET, Errno::EHOSTUNREACH => e
      Failure(APIConnectionError.new(e.message))
    end

    def decode(raw, accept)
      headers = collect_headers(raw)
      body = raw.body || ""
      decoded = (accept == :json) ? decode_json(body) : body
      Success(Response.new(status: raw.code.to_i, headers: headers, body: decoded))
    rescue JSON::ParserError => e
      Failure(APIResponseError.new("invalid JSON response: #{e.message}"))
    end

    def decode_json(body)
      body.empty? ? nil : JSON.parse(body)
    end

    def validate(response)
      response.success? ? Success(response) : Failure(map_error(response))
    end

    def stream_response(raw, &on_chunk)
      status = raw.code.to_i
      headers = collect_headers(raw)
      if status.between?(200, 299)
        raw.read_body(&on_chunk)
        Success(Response.new(status: status, headers: headers, body: nil))
      else
        body = decode_json_safe(raw.read_body)
        Failure(map_error(Response.new(status: status, headers: headers, body: body)))
      end
    end

    def decode_json_safe(body)
      decode_json(body)
    rescue JSON::ParserError
      body
    end

    def map_error(response)
      ErrorMapper.call(status: response.status, headers: response.headers, body: response.body)
    end

    def collect_headers(raw)
      raw.each_header.to_h
    end

    def build_uri(request)
      uri = URI.parse("#{@config.base_url.chomp("/")}/#{request.path.delete_prefix("/")}")
      uri.query = URI.encode_www_form(request.query) if request.query && !request.query.empty?
      uri
    end

    def build_http(uri)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = (uri.scheme == "https")
      http.open_timeout = @config.open_timeout
      http.read_timeout = @config.read_timeout
      http
    end

    def build_net_request(request, uri)
      klass = net_http_class(request.method)
      net_request = klass.new(uri.request_uri)
      apply_headers(net_request, request)
      apply_body(net_request, request)
      net_request
    end

    def net_http_class(method)
      case method
      when :get
        Net::HTTP::Get
      when :post
        Net::HTTP::Post
      when :delete
        Net::HTTP::Delete
      else
        raise ArgumentError, "unsupported HTTP method: #{method.inspect}"
      end
    end

    def apply_headers(net_request, request)
      @config.default_headers.each { |k, v| net_request[k] = v }
      request.headers.each { |k, v| net_request[k] = v }
      net_request["Content-Type"] = request.content_type if request.content_type
    end

    def apply_body(net_request, request)
      return if request.body.nil?
      net_request.body = request.body.is_a?(String) ? request.body : JSON.generate(request.body)
      net_request["Content-Type"] ||= JSON_CONTENT_TYPE
    end
  end
end
