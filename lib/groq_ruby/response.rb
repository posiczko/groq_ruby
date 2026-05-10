module GroqRuby
  # Value object representing a parsed HTTP response. The body is either a
  # decoded JSON object (Hash/Array) or a raw String for binary responses.
  Response = Data.define(:status, :headers, :body) do
    def success?
      status.between?(200, 299)
    end
  end
end
