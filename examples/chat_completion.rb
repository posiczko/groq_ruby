#!/usr/bin/env ruby
# Buffered chat completion. Reads GROQ_API_KEY from the environment.
#
# Usage:
#   GROQ_API_KEY=gsk_... bundle exec examples/chat_completion.rb

require "bundler/setup"
require "groq_ruby"

client = GroqRuby::Client.new

response = client.chat.completions.create(
  model: "llama-3.3-70b-versatile",
  messages: [
    {role: "system", content: "You are a helpful assistant."},
    {role: "user", content: "Explain the importance of low-latency LLMs in two sentences."}
  ],
  temperature: 0.5,
  max_completion_tokens: 256
)

puts(response.choices.first.message.content)
puts
puts(
  "tokens: prompt=#{response.usage.prompt_tokens} completion=#{response.usage.completion_tokens} total=#{response.usage.total_tokens}"
)
