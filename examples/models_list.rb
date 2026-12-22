#!/usr/bin/env ruby
# List the models available on the Groq account.
#
# Usage:
#   GROQ_API_KEY=gsk_... bundle exec examples/models_list.rb

require "bundler/setup"
require "groq_ruby"

client = GroqRuby::Client.new

response = client.models.list

response.data.each do |model|
  puts("%-50s owned_by=%-15s context=%s" % [model.id, model.owned_by, model.context_window])
end
