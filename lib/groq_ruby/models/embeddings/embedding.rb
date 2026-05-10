module GroqRuby
  module Models
    # A single embedding vector with its position in the request.
    class Embedding < Data.define(:embedding, :index, :object)
      extend ModelFactory
    end
  end
end
