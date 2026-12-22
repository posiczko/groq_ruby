#!/usr/bin/env ruby
# Submit a batch job referencing a previously uploaded JSONL file, then poll
# until it terminates.
#
# Usage:
#   GROQ_API_KEY=gsk_... bundle exec examples/batch.rb <input_file_id>

require "bundler/setup"
require "groq_ruby"

input_file_id = ARGV.first || abort("usage: batch.rb <input_file_id>")

client = GroqRuby::Client.new

batch = client.batches.create(
  input_file_id: input_file_id,
  endpoint: "/v1/chat/completions",
  completion_window: "24h"
)
puts("submitted batch id=#{batch.id} status=#{batch.status}")

terminal = %w[completed failed cancelled expired].freeze

loop do
  current = client.batches.retrieve(batch.id)
  puts("status=#{current.status}")
  break if terminal.include?(current.status)
  sleep(5)
end
