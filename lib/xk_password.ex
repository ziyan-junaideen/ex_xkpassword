defmodule XKPassword do
  @moduledoc """
  Generates memorable passwords from the dictionary bundled with the Ruby gem.

  Each word is drawn independently by choosing a length and then a word of that
  length. The default preset, :xkcd, produces four hyphen-separated words.
  """

  @presets %{
    xkcd: [words: 4, min_length: 4, max_length: 8, separator: "-", case_transform: nil],
    web32: [words: 4, min_length: 4, max_length: 5, separator: "-", case_transform: nil],
    wifi: [words: 6, min_length: 4, max_length: 8, separator: "-", case_transform: nil],
    security: [words: 6, min_length: 4, max_length: 8, separator: " ", case_transform: :downcase],
    apple_id: [words: 3, min_length: 4, max_length: 7, separator: "-", case_transform: nil]
  }
  @preset_names Map.new(@presets, fn {name, _options} -> {Atom.to_string(name), name} end)

  @wordlist Path.expand("../priv/google-10000-english-no-swears.txt", __DIR__)
  @external_resource @wordlist
  @words_by_length @wordlist
                   |> File.read!()
                   |> String.split("\n", trim: true)
                   |> Enum.group_by(&byte_size/1)
                   |> Map.new(fn {length, words} -> {length, List.to_tuple(words)} end)
  @range_of_random_values 4_294_967_296

  @doc """
  Generates one password from a keyword list or an atom-keyed map of options.

  The options are :preset, :words, :min_length, :max_length, :separator, and
  :case_transform. Explicit options override the preset. Preset names and case
  transforms may also be given as strings.

  The case transforms are :upcase, :downcase, and :capitalize. Use nil to choose
  lowercase or uppercase independently for each word. A nil separator joins the
  words directly.

  Raises ArgumentError for invalid options.
  """
  @spec generate(keyword() | map() | nil) :: String.t()
  def generate(options \\ [])
  def generate(nil), do: generate([])

  def generate(options) when is_map(options), do: generate(Map.to_list(options))

  def generate(options) when is_list(options) do
    unless Keyword.keyword?(options), do: raise(ArgumentError, "expected a keyword list or map")

    {preset, overrides} = Keyword.pop(options, :preset)
    settings = Keyword.validate!(overrides, Map.fetch!(@presets, preset_name(preset)))
    count = settings[:words]
    min = settings[:min_length]
    max = settings[:max_length]
    separator = settings[:separator]
    transform = case_transform(settings[:case_transform])

    unless is_integer(count) and count > 0,
      do: raise(ArgumentError, "words should be a positive integer")

    unless is_nil(separator) or (is_binary(separator) and String.valid?(separator)) do
      raise ArgumentError, "separator should be a string or nil"
    end

    unless is_integer(min) and is_integer(max) and min <= max and
             max - min < map_size(@words_by_length) and
             Enum.all?(min..max, &Map.has_key?(@words_by_length, &1)) do
      raise ArgumentError, "min_length and max_length should define a supported word length range"
    end

    Enum.map_join(1..count, separator || "", fn _ ->
      length = min + random_index(max - min + 1)
      words = Map.fetch!(@words_by_length, length)
      words |> elem(random_index(tuple_size(words))) |> transform_word(transform)
    end)
  end

  def generate(_options), do: raise(ArgumentError, "expected a keyword list or map")

  defp preset_name(nil), do: :xkcd
  defp preset_name(name) when is_map_key(@presets, name), do: name

  defp preset_name(name) when is_binary(name) do
    normalized = name |> String.trim() |> String.downcase() |> String.replace([" ", "-"], "_")
    @preset_names |> Map.get(normalized, :unknown) |> preset_name()
  end

  defp preset_name(_),
    do: raise(ArgumentError, "preset should be one of: xkcd, web32, wifi, security, apple_id")

  defp case_transform(nil), do: nil
  defp case_transform(value) when value in [:upcase, "upcase"], do: :upcase
  defp case_transform(value) when value in [:downcase, "downcase"], do: :downcase
  defp case_transform(value) when value in [:capitalize, "capitalize"], do: :capitalize

  defp case_transform(_),
    do: raise(ArgumentError, "case_transform should be one of: upcase, downcase, capitalize")

  defp transform_word(word, :upcase), do: String.upcase(word)
  defp transform_word(word, :downcase), do: String.downcase(word)
  defp transform_word(word, :capitalize), do: String.capitalize(word)

  defp transform_word(word, nil) do
    if random_index(2) == 0, do: word, else: String.upcase(word)
  end

  defp random_index(1), do: 0

  defp random_index(size) do
    <<value::32>> = :crypto.strong_rand_bytes(4)
    # Discard the incomplete group so each index has the same probability.
    limit = @range_of_random_values - rem(@range_of_random_values, size)
    if value < limit, do: rem(value, size), else: random_index(size)
  end
end
