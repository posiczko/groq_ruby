require "test_helper"
require "stringio"

class TestAudioResources < Minitest::Test
  def setup
    @client = GroqRuby::Client.new(api_key: "k", base_url: "https://api.groq.test")
  end

  def test_speech_returns_raw_audio_bytes
    stub_request(:post, "https://api.groq.test/openai/v1/audio/speech")
      .to_return(status: 200, body: "FAKE_MP3_BYTES")

    audio = @client.audio.speech.create(input: "hello", model: "playai-tts", voice: "Aaliyah-PlayAI")

    assert_equal("FAKE_MP3_BYTES", audio)
  end

  def test_speech_validates_voice_required
    assert_raises(GroqRuby::ParameterError) do
      @client.audio.speech.create(input: "x", model: "playai-tts")
    end
  end

  def test_transcription_uploads_multipart_and_returns_typed_response
    stub_request(:post, "https://api.groq.test/openai/v1/audio/transcriptions")
      .with(headers: {"Content-Type" => /multipart\/form-data/})
      .to_return(status: 200, body: "{\"text\":\"hello world\"}", headers: {"Content-Type" => "application/json"})

    response = @client.audio.transcriptions.create(
      file: StringIO.new("audio bytes"),
      filename: "audio.mp3",
      model: "whisper-large-v3"
    )

    assert_kind_of(GroqRuby::Models::Transcription, response)
    assert_equal("hello world", response.text)
  end

  def test_transcription_sends_each_timestamp_granularity_as_its_own_field
    stub_request(:post, "https://api.groq.test/openai/v1/audio/transcriptions")
      .to_return(status: 200, body: "{\"text\":\"hi\"}")

    @client.audio.transcriptions.create(
      url: "https://example.test/audio.mp3",
      model: "whisper-large-v3",
      response_format: "verbose_json",
      timestamp_granularities: %w[word segment]
    )

    assert_requested(:post, "https://api.groq.test/openai/v1/audio/transcriptions") do |request|
      values = request.body.scan(/name="timestamp_granularities\[\]"\r\n\r\n(.*?)\r\n/).flatten
      values == %w[word segment]
    end
  end

  def test_transcription_rejects_unknown_param
    error = assert_raises(GroqRuby::ParameterError) do
      @client.audio.transcriptions.create(url: "https://example.test/a.mp3", model: "whisper-large-v3", langauge: "en")
    end

    assert_equal([:langauge], error.messages.keys)
  end

  def test_transcription_requires_file_or_url
    assert_raises(GroqRuby::ParameterError) do
      @client.audio.transcriptions.create(model: "whisper-large-v3")
    end
  end

  def test_translation_returns_typed_response
    stub_request(:post, "https://api.groq.test/openai/v1/audio/translations")
      .to_return(status: 200, body: "{\"text\":\"good morning\"}", headers: {"Content-Type" => "application/json"})

    response = @client.audio.translations.create(
      file: StringIO.new("audio bytes"),
      filename: "audio.mp3",
      model: "whisper-large-v3"
    )

    assert_kind_of(GroqRuby::Models::Translation, response)
    assert_equal("good morning", response.text)
  end
end
