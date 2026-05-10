# groq_ruby examples

Each script is self-contained and reads `GROQ_API_KEY` from the environment.

```sh
export GROQ_API_KEY=gsk_...

bundle exec examples/chat_completion.rb
bundle exec examples/chat_completion_streaming.rb
bundle exec examples/chat_completion_stop.rb
bundle exec examples/embedding.rb
bundle exec examples/transcription.rb path/to/audio.mp3
bundle exec examples/translation.rb path/to/audio.mp3
bundle exec examples/speech.rb "Hello, Groq."
bundle exec examples/models_list.rb
bundle exec examples/file_upload.rb path/to/requests.jsonl
bundle exec examples/batch.rb file_abc123
bundle exec examples/error_handling.rb
bundle exec examples/mcp_agent.rb /path/to/sandbox             # needs npx
bundle exec examples/mcp_chat_with_tools.rb /path/to/sandbox   # needs npx
bundle exec examples/mcp_resources_and_prompts.rb /path/to/sandbox  # needs npx
SF_TOKEN=... bundle exec examples/mcp_http_remote.rb           # remote HTTP MCP server
```

| Script                         | Endpoint                                     | What it shows                                    |
|--------------------------------|----------------------------------------------|--------------------------------------------------|
| `chat_completion.rb`           | `POST /openai/v1/chat/completions`           | Buffered chat completion with usage info         |
| `chat_completion_streaming.rb` | same, `stream: true`                         | Token-by-token Server-Sent-Events streaming      |
| `chat_completion_stop.rb`      | same                                         | Custom `stop` sequence + reading `finish_reason` |
| `embedding.rb`                 | `POST /openai/v1/embeddings`                 | Generating an embedding vector                   |
| `transcription.rb`             | `POST /openai/v1/audio/transcriptions`       | Whisper STT from a local file                    |
| `translation.rb`               | `POST /openai/v1/audio/translations`         | Whisper STT translated into English              |
| `speech.rb`                    | `POST /openai/v1/audio/speech`               | TTS — saves a WAV to disk                        |
| `models_list.rb`               | `GET /openai/v1/models`                      | Listing available models                         |
| `file_upload.rb`               | `POST /openai/v1/files` (+ list/info/delete) | Multipart file upload lifecycle                  |
| `batch.rb`                     | `POST /openai/v1/batches` (+ retrieve poll)  | Async batch submission and status polling        |
| `error_handling.rb`            | any                                          | Catching the typed error hierarchy               |
| `mcp_agent.rb`                 | chat.completions + MCP                       | Minimal agent loop — bridge tools, dispatch tool_calls back |
| `mcp_chat_with_tools.rb`       | chat.completions + MCP                       | Heavily annotated walkthrough of the same loop, step by step |
| `mcp_resources_and_prompts.rb` | chat.completions + MCP                       | Full coverage: tools + resources (synthetic read_resource) + prompts |
| `mcp_http_remote.rb`           | MCP over HTTP Streamable transport           | Connect to a remote MCP server (no child process), list its tools |
