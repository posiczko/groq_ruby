#!/usr/bin/env ruby
# Chat completion that halts when the model emits a custom stop sequence.
#
# Usage:
#   GROQ_API_KEY=gsk_... bundle exec examples/chat_completion_stop.rb

require "bundler/setup"
require "groq_ruby"

client = GroqRuby::Client.new

response = client.chat.completions.create(
  model: "llama-3.3-70b-versatile",
  messages: [{role: "user", content: "Count from 1 to 10."}],
  stop: ", 6"
)

puts(response.choices.first.message.content)
puts("finish_reason: #{response.choices.first.finish_reason}")
