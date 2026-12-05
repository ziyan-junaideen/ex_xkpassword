defmodule XKPassword.CLI do
  @moduledoc false

  alias XKPassword.ConfigFile

  @commands [help: :boolean, info: :boolean, version: :boolean, init: :boolean]
  @generation [
    preset: :string,
    words: :integer,
    min_length: :integer,
    max_length: :integer,
    separator: :string,
    case_transform: :string
  ]
  @aliases [h: :help, i: :info, v: :version]

  @help """
  Usage: xkpassword [options]

    -h, --help                 Show help
    -i, --info                 Show information about XKPassword
    -v, --version              Show the Elixir release version
        --init                 Create ~/.xkpassword with commented defaults
        --preset NAME          xkcd, web32, wifi, security, or apple_id
        --words INTEGER        Number of words
        --min-length INTEGER   Minimum word length
        --max-length INTEGER   Maximum word length
        --separator STRING     String between words
        --case-transform NAME  upcase, downcase, or capitalize
  """

  @info """
  XKPassword by Ziyan Junaideen
  Generate memorable passwords inspired by https://xkcd.com/936/.
  This Elixir library and CLI are based on https://github.com/jdeen/xkpassword.
  """

  def main(args), do: System.halt(run(args))

  def run(args, path \\ ConfigFile.default_path()) do
    case OptionParser.parse(args, strict: @commands ++ @generation, aliases: @aliases) do
      {options, [], []} ->
        dispatch(options, path)

      {_options, _arguments, [{flag, _value} | _]} ->
        report_error("Invalid option or value for #{flag}. See xkpassword --help.")

      {_options, [argument | _], []} ->
        report_error("Unexpected argument #{inspect(argument)}. See xkpassword --help.")
    end
  rescue
    error in ArgumentError -> report_error(Exception.message(error))
  end

  defp dispatch(options, path) do
    cond do
      options[:init] ->
        case ConfigFile.initialize(path) do
          :ok -> output("Created #{path}")
          {:error, message} -> report_error(message)
        end

      options[:help] || options[:info] || options[:version] ->
        if options[:help], do: IO.write(@help)
        if options[:info], do: IO.write(@info)
        if options[:version], do: IO.puts(to_string(Application.spec(:xkpassword, :vsn)))
        0

      true ->
        case ConfigFile.load(path) do
          {:ok, config} ->
            overrides = options |> Keyword.drop(Keyword.keys(@commands)) |> Map.new()
            output(XKPassword.generate(Map.merge(config, overrides)))

          {:error, message} ->
            report_error(message)
        end
    end
  end

  defp output(message) do
    IO.puts(message)
    0
  end

  defp report_error(message) do
    IO.puts(:stderr, message)
    1
  end
end
