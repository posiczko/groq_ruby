# frozen_string_literal: true

require_relative "lib/groq_ruby/version"

Gem::Specification.new do |spec|
  spec.name = "groq_ruby"
  spec.version = GroqRuby::VERSION
  spec.authors = ["Pawel Osiczko"]
  spec.email = ["p.osiczko@tetrapyloctomy.org"]

  spec.summary = "Ruby client for the Groq API."
  spec.description = <<~DESC
    Idiomatic Ruby client for Groq's OpenAI-compatible API. Covers chat
    completions (sync + streaming), embeddings, audio (speech, transcription,
    translation), models, files, and batches. Built on Net::HTTP, with
    parameter validation via dry-schema and internal Result-based control
    flow via dry-monads.
  DESC
  spec.homepage = "https://github.com/posiczko/groq_ruby"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2.0"
  spec.metadata["allowed_push_host"] = "https://rubygems.org"
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata["bug_tracker_uri"] = "#{spec.homepage}/issues"
  spec.metadata["documentation_uri"] = "#{spec.homepage}#readme"

  # Require MFA for pushes to defend the supply chain. A leaked or stolen
  # rubygems API key alone cannot publish a new version.
  # https://guides.rubygems.org/mfa-requirement-opt-in/
  spec.metadata["rubygems_mfa_required"] = "true"

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) ||
        f.start_with?(*%w[bin/ docs/ Gemfile .gitignore test/ .github/ .gitleaks.toml .pre-commit-config.yaml .rubyfmtignore])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_dependency("dry-monads", "~> 1.6")
  spec.add_dependency("dry-schema", "~> 1.13")
  spec.add_dependency("event_stream_parser", "~> 1.0")
  spec.add_dependency("zeitwerk", "~> 2.6")
end
