#!/usr/bin/env ruby
# Translate non-English speech to English text.
#
# Usage:
#   GROQ_API_KEY=gsk_... bundle exec examples/translation.rb path/to/audio.mp3

require "bundler/setup"
require "groq_ruby"

audio_path = ARGV.first || abort("usage: translation.rb <audio-file>")

client = GroqRuby::Client.new

response = File.open(audio_path, "rb") do |file|
  client.audio.translations.create(
    file: file,
    filename: File.basename(audio_path),
    model: "whisper-large-v3"
  )
end

puts(response.text)
