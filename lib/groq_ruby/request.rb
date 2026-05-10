module GroqRuby
  # Value object describing a single HTTP request. Built by resources,
  # consumed by {Transport}. Immutable.
  Request = Data.define(:method, :path, :query, :body, :headers, :content_type) do
    def initialize(method:, path:, query: nil, body: nil, headers: {}, content_type: nil)
      super
    end

    def with_headers(extra)
      with(headers: headers.merge(extra))
    end
  end
end
