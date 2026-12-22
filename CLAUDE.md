# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this gem is

`groq_ruby` is an idiomatic Ruby client for the [Groq](https://groq.com)
API. It mirrors the surface of the official `groq-python` SDK and is
**not** an official Groq product — its wire protocol and resource
layout come from the publicly available python SDK at
<https://github.com/groq/groq-python>.

The `README.md` is the user-facing documentation. This file documents
the *internal* conventions and constraints — read it before changing
architecture, dependencies, or naming.

> Note: the parent directory `/Users/pablo/code/posiczko/CLAUDE.md`
> documents a different project (Ougai). It does not apply here.

## Architectural constraints

These are deliberate, non-negotiable choices. Don't change them without
explicit discussion:

- **No global state, no `GroqRuby.configure`.** Configuration is
  per-`Client` instance. Multi-tenant code holds multiple clients.
  Constructor reads `GROQ_API_KEY` / `GROQ_BASE_URL` /
  `GROQ_CUSTOM_HEADERS` from env as a
  default — that's it.
- **`Net::HTTP` only.** No Faraday/HTTParty/http.rb dependency. Single
  shared `GroqRuby::Transport` instance per client. Resources never
  open their own sockets.
- **Internal control flow uses `dry-monads` `Result` + Do notation**
  inside `Transport`. The *public* API raises typed exceptions
  (`AuthenticationError`, `RateLimitError`, ...) — `Resources::Base`
  unwraps the `Failure` and re-raises so callers don't see Result.
- **Per-call parameter validation via `dry-schema`** raises
  `ParameterError` *before* any HTTP request fires. Schemas live next
  to each resource (e.g. `Resources::Chat::Completions::SCHEMA`).
- **Response models are frozen `Data` classes** under
  `GroqRuby::Models::*`, each with a `from_hash` factory via the
  `ModelFactory` mixin. Coerce nested types via `coerce :field, with:`.
- **Single class per file** so Zeitwerk autoloads cleanly. The two
  exceptions to "one constant per file" (the error families and the
  per-domain model groups) live in collapsed sub-directories
  (`lib/groq_ruby/errors/`, `lib/groq_ruby/models/<domain>/`); see the
  `loader.collapse` calls in `lib/groq_ruby.rb`.
- **No `require_relative` in `lib/`.** Zeitwerk autoloads everything.
  The gemspec's `require_relative "lib/groq_ruby/version"` is the only
  exception (gemspec runs before zeitwerk; zeitwerk's `for_gem`
  ignores `version.rb` automatically).
- **MCP integration is client-side orchestration**, not a Groq API
  feature. The bridge speaks JSON-RPC 2.0 to MCP servers and converts
  their tools to OpenAI-shaped function tools. Don't suggest adding a
  request-side `mcp_servers:` parameter — Groq's API doesn't accept one.
- **MCP transports are pluggable; protocol versions are pluggable.**
  `Transports::Stdio` (child process) and `Transports::HttpStreamable`
  (single HTTPS endpoint) are siblings. `Protocol::V2024_11_05` and
  `Protocol::V2025_11_25` are sibling protocol objects, each owning the
  `initialize` payload shape and the version string. `Client.connect`
  dispatches both transport and default protocol off the config class
  (`ServerConfig` → stdio + V2024_11_05, `HttpServerConfig` → HTTP +
  V2025_11_25); both are overridable via the `protocol:` kwarg. Don't
  consolidate transports into the Client or push protocol-version
  choice up to a global constant — per-instance is the design.

## Layout

- `lib/groq_ruby.rb` — entry point: zeitwerk setup with inflections
  (acronyms: `MCP`, `APIError` family) and collapsed sub-dirs.
- `lib/groq_ruby/{client,configuration,transport,request,response,multipart,error_mapper,version}.rb` — top-level plumbing.
- `lib/groq_ruby/errors/*.rb` — error classes (collapsed → `GroqRuby::*`).
- `lib/groq_ruby/resources/{chat,audio}/*.rb` and `lib/groq_ruby/resources/*.rb` — one class per API surface.
- `lib/groq_ruby/models/{chat,audio,embeddings,files,batches}/*.rb` — collapsed → `GroqRuby::Models::*`.
- `lib/groq_ruby/streaming/*.rb` — SSE adapter (`event_stream_parser`) + `ChunkStream` enumerable.
- `lib/groq_ruby/mcp/*.rb` — MCP client, bridge, transports, protocol objects, error families (collapsed). `MCP::PROTOCOL_VERSION` lives in `mcp.rb` (kept for backward compat — points at the V2024_11_05 wire string).
- `lib/groq_ruby/mcp/transports/{stdio,http_streamable}.rb` — one transport per file.
- `lib/groq_ruby/mcp/protocol/{v2024_11_05,v2025_11_25}.rb` — versioned protocol objects under `MCP::Protocol::*`. Class names contain underscores deliberately (mirroring the wire format).
- `sig/groq_ruby.rbs` — public-API RBS sigs. Keep in sync when adding public API.
- `test/**/test_*.rb` — Minitest. Real network calls are forbidden — every HTTP test stubs via WebMock; every MCP test uses `test/support/fake_mcp_transport.rb`.
- `examples/*.rb` — runnable scripts. Each starts with `require "bundler/setup"; require "groq_ruby"`.

## Commands

- `bin/setup` — `bundle install` wrapper.
- `bin/console` — IRB with the gem preloaded.
- `bundle exec rake` — default: `test` + `lint` (rubyfmt) + `types:validate` (RBS validate). All three must pass.
- `bundle exec rake test` — Minitest suite.
- `bundle exec rake test TESTOPTS="--name=/pattern/"` — subset.
- `bundle exec rake lint` / `lint:all:autocorrect` — rubyfmt check / autofix.
- `bundle exec rake types:validate` — `rbs validate` against `sig/`.
- `bundle exec rake gem:build` / `install` / `release` — gem packaging (release is maintainer-only; it runs the default checks, then tags `vX.Y.Z`, pushes and publishes — don't create the tag by hand, or the push is skipped).

## Conventions

- Ruby 3.2+ (the gemspec pins `>= 3.2.0`).
- Style is whatever `rubyfmt` produces (`brew install rubyfmt`); there is no rubocop. Run autocorrect before committing.
- `.rubyfmtignore` lists the paths rubyfmt skips. Keep it in step with the `exclude` pattern in `.pre-commit-config.yaml` — rubyfmt only honors the ignore file when walking a directory, not when given file paths, which is how the hook calls it.
- Prefer `git mv` when reorganising files so history is preserved.
- Bump `GroqRuby::VERSION` in `lib/groq_ruby/version.rb` for releases; the gemspec reads it via `require_relative`.
- Steep is intentionally **not** part of the default rake. Steep 2.0 crashes on `Data.define do ... end` blocks (upstream). RBS validate is enough for v1.
- CI (`.github/workflows/main.yml`) currently has a placeholder branch (`.invalid`) and a non-existent Ruby version (`'4.0.3'`) in the matrix — pre-existing scaffolding issue, fix when wiring CI for real.

## When extending the gem

- New API endpoint → new `Resources::...` class (sub-class of
  `Resources::Base`) + a `Models::...` Data class for the response.
  Mirror the python SDK's parameter names verbatim.
- New error condition → add a class under `lib/groq_ruby/errors/`
  matching the file naming (one class per file). Update the README's
  error-hierarchy table.
- New MCP capability → add a `Client` method first, then expose via
  `Bridge` if the LLM should be able to use it through chat
  completions. Probe optional capabilities gracefully (catch
  `JsonRpcError` / `-32601`).
- New MCP transport → add a class under
  `lib/groq_ruby/mcp/transports/` that `include Transport` (so
  `send_message`/`on_message`/`stop` are mandatory) + a sibling config
  class (`<Name>ServerConfig`) at `lib/groq_ruby/mcp/`. Wire the
  dispatch in `Client.build_transport` / `Client.default_protocol_for`.
- New MCP protocol version → add a class under
  `lib/groq_ruby/mcp/protocol/` (filename uses the wire format, e.g.
  `v2025_11_25.rb` → `Protocol::V2025_11_25`) and register it in
  `Protocol.registry`. Add a Zeitwerk inflection in `lib/groq_ruby.rb`.
- New public method → add a YARD `@param`/`@return`/`@raise` and
  update `sig/groq_ruby.rbs`.
