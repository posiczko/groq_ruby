#!/usr/bin/env ruby
# Transcribe a local audio file with Whisper.
#
# Usage:
#   GROQ_API_KEY=gsk_... bundle exec examples/transcription.rb path/to/audio.mp3

require "bundler/setup"
require "groq_ruby"

audio_path = ARGV.first || abort("usage: transcription.rb <audio-file>")

client = GroqRuby::Client.new

response = File.open(audio_path, "rb") do |file|
  client.audio.transcriptions.create(
    file: file,
    filename: File.basename(audio_path),
    model: "whisper-large-v3-turbo",
    response_format: "json"
  )
end

puts(response.text)
