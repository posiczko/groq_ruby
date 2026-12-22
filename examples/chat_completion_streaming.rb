#!/usr/bin/env ruby
# Streaming chat completion. Each chunk is yielded as it arrives.
#
# Usage:
#   GROQ_API_KEY=gsk_... bundle exec examples/chat_completion_streaming.rb

require "bundler/setup"
require "groq_ruby"

client = GroqRuby::Client.new

client
  .chat
  .completions
  .create(
    model: "llama-3.3-70b-versatile",
    messages: [
      {role: "user", content: "Write a short poem about latency."}
    ],
    stream: true
  ) do |chunk|
    delta = chunk.choices.first.delta.content
    print(delta) if delta
  end

puts
