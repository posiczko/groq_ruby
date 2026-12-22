#!/usr/bin/env ruby
# Demonstrates the error hierarchy. Every API failure raises a subclass of
# GroqRuby::APIError so callers can rescue the base class and degrade
# gracefully — or pattern-match on a specific status code.
#
# Usage:
#   GROQ_API_KEY=invalid bundle exec examples/error_handling.rb

require "bundler/setup"
require "groq_ruby"

client = GroqRuby::Client.new

begin
  client.chat.completions.create(
    model: "llama-3.3-70b-versatile",
    messages: [{role: "user", content: "Hi"}]
  )
rescue GroqRuby::AuthenticationError => e
  warn("auth failed (status #{e.status}): #{e.message}")
rescue GroqRuby::RateLimitError => e
  warn("rate limited: #{e.message}")
rescue GroqRuby::APIStatusError => e
  warn("status #{e.status}: #{e.message}")
rescue GroqRuby::APIConnectionError => e
  warn("network: #{e.message}")
end
