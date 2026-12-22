$LOAD_PATH.unshift(File.expand_path("../lib", __dir__))
require "groq_ruby"

require "minitest/autorun"
require "webmock/minitest"

WebMock.disable_net_connect!
