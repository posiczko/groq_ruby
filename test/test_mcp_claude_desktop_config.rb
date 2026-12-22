require "test_helper"
require "tempfile"

class TestMcpClaudeDesktopConfig < Minitest::Test
  def test_parse_returns_one_server_config_per_entry
    configs = GroqRuby::MCP::ClaudeDesktopConfig.parse(
      {
        "mcpServers" => {
          "fs" => {"command" => "npx", "args" => ["-y", "@mcp/fs", "/tmp"]},
          "weather" => {"command" => "weatherd", "args" => []}
        }
      }
    )

    assert_equal(2, configs.size)
    assert_equal(["fs", "weather"], configs.map(&:name))
    assert_equal("npx", configs.first.command)
    assert_equal(["-y", "@mcp/fs", "/tmp"], configs.first.args)
  end

  def test_parse_expands_vars_from_servers_env_block
    configs = GroqRuby::MCP::ClaudeDesktopConfig.parse(
      {
        "mcpServers" => {
          "sf" => {
            "command" => "npx",
            "args" => ["-y", "mcp-remote@latest", "https://example", "--header", "Authorization: Bearer ${SF_PAT}"],
            "env" => {"SF_PAT" => "secret-token"}
          }
        }
      }
    )

    assert_equal("Authorization: Bearer secret-token", configs.first.args.last)
    assert_equal({"SF_PAT" => "secret-token"}, configs.first.env)
  end

  def test_parse_falls_back_to_process_env_when_var_missing_from_block
    ENV["FOO_BAR_TOKEN"] = "from-process-env"
    configs = GroqRuby::MCP::ClaudeDesktopConfig.parse(
      {
        "mcpServers" => {
          "x" => {"command" => "true", "args" => ["--token=${FOO_BAR_TOKEN}"]}
        }
      }
    )

    assert_equal("--token=from-process-env", configs.first.args.first)
  ensure
    ENV.delete("FOO_BAR_TOKEN")
  end

  def test_parse_raises_on_unresolved_var
    ENV.delete("DEFINITELY_NOT_SET_VARIABLE")

    error = assert_raises(GroqRuby::ConfigurationError) do
      GroqRuby::MCP::ClaudeDesktopConfig.parse(
        {
          "mcpServers" => {"x" => {"command" => "true", "args" => ["${DEFINITELY_NOT_SET_VARIABLE}"]}}
        }
      )
    end

    assert_includes(error.message, "DEFINITELY_NOT_SET_VARIABLE")
  end

  def test_parse_raises_when_command_missing
    assert_raises(GroqRuby::ConfigurationError) do
      GroqRuby::MCP::ClaudeDesktopConfig.parse({"mcpServers" => {"x" => {"args" => []}}})
    end
  end

  def test_parse_accepts_json_string
    json = "{\"mcpServers\":{\"x\":{\"command\":\"true\",\"args\":[]}}}"

    configs = GroqRuby::MCP::ClaudeDesktopConfig.parse(json)

    assert_equal("true", configs.first.command)
  end

  def test_parse_returns_empty_when_mcpServers_missing
    assert_equal([], GroqRuby::MCP::ClaudeDesktopConfig.parse({}))
  end

  def test_load_reads_file
    Tempfile.create(["mcp", ".json"]) do |f|
      f.write("{\"mcpServers\":{\"x\":{\"command\":\"true\",\"args\":[]}}}")
      f.flush

      configs = GroqRuby::MCP::ClaudeDesktopConfig.load(f.path)

      assert_equal("x", configs.first.name)
    end
  end
end
