#!/usr/bin/env ruby
# Generate an embedding vector for a piece of text.
#
# Usage:
#   GROQ_API_KEY=gsk_... bundle exec examples/embedding.rb

require "bundler/setup"
require "groq_ruby"

client = GroqRuby::Client.new

response = client.embeddings.create(
  model: "nomic-embed-text-v1_5",
  input: "Groq makes inference very fast."
)

vector = response.data.first.embedding
puts("vector length: #{vector.is_a?(Array) ? vector.size : "(base64)"}")
puts("first 5 dims: #{vector.first(5).inspect}") if vector.is_a?(Array)
puts("tokens: #{response.usage.prompt_tokens}")
