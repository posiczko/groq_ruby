# Changelog

All notable changes to this project will be documented in this file. The
format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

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
