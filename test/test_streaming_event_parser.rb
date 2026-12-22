require "test_helper"

class TestStreamingEventParser < Minitest::Test
  def test_parses_concatenated_chunks_into_events
    parser = GroqRuby::Streaming::EventParser.new
    captured = []

    parser.feed("data: hello\n\ndata: world") { |_e, data, _i, _r| captured << data }
    parser.feed("\n\n") { |_e, data, _i, _r| captured << data }

    assert_equal(["hello", "world"], captured)
  end

  def test_handles_event_field
    parser = GroqRuby::Streaming::EventParser.new
    captured = []

    parser.feed("event: ping\ndata: \"keepalive\"\n\n") { |event, data, _i, _r| captured << [event, data] }

    assert_equal([["ping", "\"keepalive\""]], captured)
  end
end
