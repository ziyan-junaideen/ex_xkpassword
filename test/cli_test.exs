defmodule XKPassword.CLITest do
  use ExUnit.Case

  import ExUnit.CaptureIO

  alias XKPassword.CLI

  @moduletag :tmp_dir

  setup %{tmp_dir: directory}, do: %{path: Path.join(directory, ".xkpassword")}

  test "generates one password without a config file", %{path: path} do
    output =
      capture_io(fn ->
        assert CLI.run(["--preset", "security"], path) == 0
      end)

    assert output =~ ~r/^[a-z]{4,8}(?: [a-z]{4,8}){5}\n\z/
  end

  test "initializes a commented config and refuses to overwrite it", %{path: path} do
    output = capture_io(fn -> assert CLI.run(["--init", "--help"], path) == 0 end)
    assert output == "Created #{path}\n"

    content = File.read!(path)
    assert content =~ "# Global defaults for the xkpassword CLI."
    assert capture_io(fn -> assert CLI.run([], path) == 0 end) =~ ~r/\n\z/

    error = capture_io(:stderr, fn -> assert CLI.run(["--init"], path) == 1 end)
    assert error == "#{path} already exists\n"
    assert File.read!(path) == content
  end

  test "CLI flags override config and explicit config overrides preset defaults", %{path: path} do
    File.write!(path, """
    preset: security
    words: "6"
    separator: "."
    MIN-LENGTH: 5
    max_length: 5
    """)

    output =
      capture_io(fn ->
        assert CLI.run(["--words", "3", "--separator", "-"], path) == 0
      end)

    assert output =~ ~r/^[a-z]{5}(?:-[a-z]{5}){2}\n\z/

    output =
      capture_io(fn ->
        assert CLI.run(["--preset=apple-id", "--case-transform", "upcase"], path) == 0
      end)

    assert output =~ ~r/^[A-Z]{5}(?:\.[A-Z]{5}){5}\n\z/
  end

  test "help, info, and version bypass invalid config and retain their order", %{path: path} do
    File.write!(path, "words: [many\n")

    output = capture_io(fn -> assert CLI.run(["-v", "-i", "-h"], path) == 0 end)

    assert output =~ ~r/\AUsage: xkpassword.*XKPassword by Ziyan Junaideen/s
    assert String.ends_with?(output, "\n#{Mix.Project.config()[:version]}\n")
  end

  test "reports malformed and invalid config on stderr", %{path: path} do
    for {data, message} <- [
          {"words: [many\n", "Could not parse"},
          {"- words\n", "must contain a YAML mapping"},
          {"unknown: true\n", "Unsupported config option"},
          {"words: many\n", "words should be an integer"},
          {"separator: true\n", "separator should be a string"}
        ] do
      File.write!(path, data)
      error = capture_io(:stderr, fn -> assert CLI.run(["--words", "4"], path) == 1 end)
      assert error =~ message
      assert error =~ path
    end
  end

  test "reports invalid flags and generator values on stderr", %{path: path} do
    for {args, message} <- [
          {["--words", "many"], "--words"},
          {["--words"], "--words"},
          {["--unknown"], "--unknown"},
          {["unexpected"], "Unexpected argument"},
          {["--case-transform=invalid"], "case_transform should be one of"}
        ] do
      error = capture_io(:stderr, fn -> assert CLI.run(args, path) == 1 end)
      assert error =~ message
    end
  end
end
