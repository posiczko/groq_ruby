#!/usr/bin/env ruby
# Upload a JSONL file for use with the batch API, then list, info, and delete.
#
# Usage:
#   GROQ_API_KEY=gsk_... bundle exec examples/file_upload.rb path/to/requests.jsonl

require "bundler/setup"
require "groq_ruby"

path = ARGV.first || abort("usage: file_upload.rb <jsonl-file>")

client = GroqRuby::Client.new

uploaded = File.open(path, "rb") do |file|
  client.files.create(file: file, filename: File.basename(path), purpose: "batch")
end

puts("uploaded id=#{uploaded.id} bytes=#{uploaded.bytes}")

info = client.files.info(uploaded.id)
puts("info: filename=#{info.filename} purpose=#{info.purpose}")

deleted = client.files.delete(uploaded.id)
puts("deleted=#{deleted.deleted}")
