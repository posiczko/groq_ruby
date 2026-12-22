require "test_helper"
require "stringio"

class TestMultipart < Minitest::Test
  def test_text_part_is_encoded
    multipart = GroqRuby::Multipart.new(
      [GroqRuby::Multipart::Part.text("model", "whisper-large-v3")],
      boundary: "BOUND"
    )

    body = multipart.body
    assert_includes(body, "--BOUND\r\n")
    assert_includes(body, "Content-Disposition: form-data; name=\"model\"\r\n\r\nwhisper-large-v3\r\n")
    assert(body.end_with?("--BOUND--\r\n"))
  end

  def test_file_part_includes_filename_and_content_type
    file = StringIO.new("audio bytes")
    multipart = GroqRuby::Multipart.new(
      [GroqRuby::Multipart::Part.file("file", io: file, filename: "audio.mp3", content_type: "audio/mpeg")],
      boundary: "B"
    )

    body = multipart.body
    assert_includes(body, "Content-Disposition: form-data; name=\"file\"; filename=\"audio.mp3\"\r\n")
    assert_includes(body, "Content-Type: audio/mpeg\r\n")
    assert_includes(body, "audio bytes")
  end

  def test_content_type_includes_boundary
    multipart = GroqRuby::Multipart.new([], boundary: "abc123")

    assert_equal("multipart/form-data; boundary=abc123", multipart.content_type)
  end
end
