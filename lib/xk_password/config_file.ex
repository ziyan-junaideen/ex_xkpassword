defmodule XKPassword.ConfigFile do
  @moduledoc false

  @integer_options [:words, :min_length, :max_length]
  @options Map.new(@integer_options ++ [:preset, :separator, :case_transform], fn key ->
             {Atom.to_string(key), key}
           end)

  @template """
  # Global defaults for the xkpassword CLI.
  # Remove the leading "#" from any setting you want to enable.
  #
  # Presets: xkcd, web32, wifi, security, apple_id
  # Case transforms: upcase, downcase, capitalize
  #
  # preset: wifi
  # words: 6
  # min_length: 4
  # max_length: 8
  # separator: "-"
  # case_transform: capitalize
  """

  def default_path, do: Path.join(System.user_home!(), ".xkpassword")

  def load(path) do
    case File.read(path) do
      {:ok, yaml} -> parse(yaml, path)
      {:error, :enoent} -> {:ok, %{}}
      {:error, reason} -> {:error, "Could not read #{path}: #{:file.format_error(reason)}"}
    end
  end

  def initialize(path) do
    case File.write(path, @template, [:exclusive]) do
      :ok -> :ok
      {:error, :eexist} -> {:error, "#{path} already exists"}
      {:error, reason} -> {:error, "Could not create #{path}: #{:file.format_error(reason)}"}
    end
  end

  defp parse(yaml, path) do
    case YamlElixir.read_all_from_string(yaml, max_nodes: 1_000) do
      {:ok, []} -> {:ok, %{}}
      {:ok, [nil | _]} -> {:ok, %{}}
      {:ok, [data | _]} when is_map(data) -> normalize(data, path)
      {:ok, _} -> {:error, "#{path} must contain a YAML mapping of options"}
      {:error, error} -> {:error, "Could not parse #{path}: #{Exception.message(error)}"}
    end
  end

  defp normalize(data, path) do
    Enum.reduce_while(data, {:ok, %{}}, fn {raw_key, raw_value}, {:ok, options} ->
      with {:ok, key} <- normalize_key(raw_key),
           {:ok, value} <- normalize_value(key, raw_value) do
        {:cont, {:ok, Map.put(options, key, value)}}
      else
        :error -> {:halt, {:error, "Unsupported config option #{inspect(raw_key)} in #{path}"}}
        {:error, message} -> {:halt, {:error, "#{message} in #{path}"}}
      end
    end)
  end

  defp normalize_key(key) when is_binary(key) do
    normalized = key |> String.trim() |> String.downcase() |> String.replace([" ", "-"], "_")
    Map.fetch(@options, normalized)
  end

  defp normalize_key(_), do: :error

  defp normalize_value(key, value) when key in @integer_options do
    case parse_integer(value) do
      {:ok, integer} -> {:ok, integer}
      :error -> {:error, "#{key} should be an integer"}
    end
  end

  defp normalize_value(_key, value) when is_binary(value) or is_nil(value), do: {:ok, value}
  defp normalize_value(key, _value), do: {:error, "#{key} should be a string or left unset"}

  defp parse_integer(value) when is_integer(value), do: {:ok, value}

  defp parse_integer(value) when is_binary(value) do
    case value |> String.trim() |> Integer.parse() do
      {integer, ""} -> {:ok, integer}
      _ -> :error
    end
  end

  defp parse_integer(_), do: :error
end
