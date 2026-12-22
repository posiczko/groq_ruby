# Changelog

All notable changes to this project will be documented in this file. The
format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.3.0]

Ports the API-facing changes from `groq-python` 1.3.0 through 1.7.0.

### Added

- `Client.new(default_headers:)` and the `GROQ_CUSTOM_HEADERS` env var
  (newline-separated `Name: value` pairs) attach extra headers to every
  request. Explicit headers win over the env var, and both can replace
  the built-in headers.

### Changed

- `chat.completions.create` accepts `reasoning_effort: nil`, sent as
  `null` to select the model default. Documented the values supported by
  `qwen/qwen3.8-27b`.
- `APIError` now carries `body`, previously only on `APIStatusError`.
- **Breaking:** every `create` method raises `ParameterError` for unknown
  parameters, which were previously ignored.

### Fixed

- `chat.completions.create` silently dropped `include_reasoning`,
  `citation_options`, `documents`, `search_settings`, `compound_custom`,
  `disable_tool_validation`, `store`, `include_domains`,
  `exclude_domains`, `functions` and `function_call`. They are now sent.
- Errors reported mid-stream raise `APIError` instead of yielding an
  empty chunk.
- `audio.transcriptions.create` sends `timestamp_granularities` as
  repeated `timestamp_granularities[]` fields.

### Development

- Replaced rubocop and standard with `rubyfmt`, and reformatted the code
  base. No change in behaviour.
- Added pre-commit hooks: gitleaks, bundler-audit and `rubyfmt --check`.
- `bundle exec rake` now reaches RBS validation; the old lint task ended
  the run before it.
- `rake gem:release` runs all checks before tagging and publishing.

## [0.2.0]

Adds HTTP-based MCP transport support and per-protocol-version selection,
so Groq agents can talk to remote MCP servers (HTTP/HTTPS) in addition
to local stdio-launched ones.

### Added — MCP

- `GroqRuby::MCP::HttpServerConfig` — describes a remote MCP server
  (URL + extra headers, e.g. for bearer auth). Sibling of `ServerConfig`.
- `GroqRuby::MCP::Transports::HttpStreamable` — implements the MCP
  HTTP Streamable transport (single endpoint POST with JSON or SSE
  response, `Mcp-Session-Id` header captured and echoed,
  `MCP-Protocol-Version` header on every request, best-effort `DELETE`
  on `stop`). Each request runs on a background thread; `stop` joins
  all in-flight threads before terminating the session.
- `GroqRuby::MCP::Protocol` — registry of versioned protocol objects
  with `Protocol.for(version)`, `Protocol.default`. Each protocol
  object owns its `initialize` payload shape and version string.
- `GroqRuby::MCP::Protocol::V2024_11_05` — original public release
  protocol (the pre-existing default for stdio servers).
- `GroqRuby::MCP::Protocol::V2025_11_25` — capability stub for the
  newest spec; future PRs will add the tasks API surface.
- `Client.new` and `Client.connect` accept a `protocol:` kwarg.
  `Client#protocol` exposes the active protocol object.
- `Client.connect` now dispatches the transport by config type:
  `ServerConfig` → stdio + 2024-11-05, `HttpServerConfig` → HTTP
  Streamable + 2025-11-25. Both transport choice and protocol are
  overridable.
- `Bridge` accepts mixed `ServerConfig` and `HttpServerConfig` arrays
  transparently — no API change required.
- New example: `examples/mcp_http_remote.rb`.

### Changed

- `Client.connect` signature: gained `protocol:` kwarg (default `nil`,
  resolved from config type). Existing callers passing only a stdio
  `ServerConfig` are unaffected.

### Notes

- HTTP transport currently lacks the long-lived `GET` SSE channel for
  server-initiated notifications without an in-flight request; that
  arrives with the tasks-API follow-up. Server-initiated frames
  interleaved on a `POST` SSE response are dispatched normally.
- Sticking with `MCP::PROTOCOL_VERSION = "2024-11-05"` as the
  top-level constant for backward compatibility; per-instance protocol
  selection is the forward-compatible API.

## [0.1.0]

Initial release. Idiomatic Ruby client for the Groq API, mirroring the
surface of the [`groq-python`](https://github.com/groq/groq-python) SDK.

### Added — Groq API

- `GroqRuby::Client` exposes `chat`, `embeddings`, `audio`, `models`,
  `files`, and `batches` resources.
- Chat completions: buffered responses and Server-Sent-Events streaming
  (block form or `Enumerable`-returning `ChunkStream`).
- Function (tool) calling: pass `tools:` / `tool_choice:` directly to
  `chat.completions.create`.
- Embeddings: `client.embeddings.create(model:, input:)`.
- Audio: `speech` (TTS, returns raw bytes), `transcriptions`, and
  `translations` (multipart upload + Whisper).
- Models: `list`, `retrieve`, `delete`.
- Files lifecycle: `create`, `list`, `info`, `content` (binary), `delete`.
- Batches: `create`, `retrieve`, `list`, `cancel`.

### Added — MCP (Model Context Protocol)

- `GroqRuby::MCP::Client` — stdio MCP client with `initialize`
  handshake, `tools/list`, `tools/call`, `resources/list`,
  `resources/read`, `prompts/list`, `prompts/get`, `supports?`.
- `GroqRuby::MCP::Bridge` — wires one or more MCP servers into Groq's
  `chat.completions(tools:)` parameter. Surfaces tools (namespaced
  `<server>__<tool>`), resources (via a synthetic
  `<server>__read_resource(uri)` tool), and prompts (`bridge.prompts`,
  `bridge.get_prompt`). Optional capabilities are probed gracefully.
- `GroqRuby::MCP::ClaudeDesktopConfig` — loads the same
  `claude_desktop_config.json` shape (with `${VAR}` expansion against
  per-server `env` block first, then process `ENV`) and returns
  `Array<ServerConfig>`.

### Added — infrastructure

- Typed response models (`Data` definitions, frozen) with recursive
  `from_hash` coercion for nested choices/messages/usage/etc.
- Per-call parameter validation via `dry-schema` raising
  `ParameterError` before any HTTP request fires.
- Internal transport pipeline uses `dry-monads` `Result` + Do notation
  for short-circuiting on transport failures, mapped to a typed
  exception hierarchy at the public boundary
  (`AuthenticationError`, `RateLimitError`, `BadRequestError`, etc.).
- RBS signatures for the public API (`sig/groq_ruby.rbs`).
- `examples/` directory with one runnable script per major endpoint
  plus three MCP variants (minimal, annotated walkthrough, full
  resources+prompts coverage).
