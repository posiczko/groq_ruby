#!/usr/bin/env ruby
# Synthesise speech from text (TTS) and write it to a file.
#
# Usage:
#   GROQ_API_KEY=gsk_... bundle exec examples/speech.rb "Hello, Groq."

require "bundler/setup"
require "groq_ruby"

text = ARGV.first || "Hello from Groq."

client = GroqRuby::Client.new

audio_bytes = client.audio.speech.create(
  input: text,
  model: "playai-tts",
  voice: "Aaliyah-PlayAI",
  response_format: "wav"
)

out = "speech.wav"
File.binwrite(out, audio_bytes)
puts("wrote #{out} (#{audio_bytes.bytesize} bytes)")
