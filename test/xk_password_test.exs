defmodule XKPasswordTest do
  use ExUnit.Case, async: true

  test "uses the Ruby preset defaults" do
    for {options, pattern} <- [
          {[], ~r/^(?:[a-z]{4,8}|[A-Z]{4,8})(?:-(?:[a-z]{4,8}|[A-Z]{4,8})){3}$/},
          {[preset: :web32], ~r/^(?:[a-z]{4,5}|[A-Z]{4,5})(?:-(?:[a-z]{4,5}|[A-Z]{4,5})){3}$/},
          {[preset: :wifi], ~r/^(?:[a-z]{4,8}|[A-Z]{4,8})(?:-(?:[a-z]{4,8}|[A-Z]{4,8})){5}$/},
          {[preset: :security], ~r/^[a-z]{4,8}(?: [a-z]{4,8}){5}$/},
          {[preset: " Apple-ID "],
           ~r/^(?:[a-z]{4,7}|[A-Z]{4,7})(?:-(?:[a-z]{4,7}|[A-Z]{4,7})){2}$/}
        ] do
      assert XKPassword.generate(options) =~ pattern
    end
  end

  test "explicit options override the preset and accept atom-keyed maps" do
    assert XKPassword.generate(%{
             preset: :security,
             min_length: 3,
             max_length: 3,
             words: 2,
             separator: ".",
             case_transform: "capitalize"
           }) =~ ~r/^[A-Z][a-z]{2}\.[A-Z][a-z]{2}$/
  end

  test "uses the bundled dictionary and accepts empty separators" do
    assert XKPassword.generate(
             words: 2,
             min_length: 18,
             max_length: 18,
             separator: nil,
             case_transform: :upcase
           ) == "TELECOMMUNICATIONSTELECOMMUNICATIONS"
  end

  test "rejects invalid options before drawing a password" do
    for {options, message} <- [
          {[preset: "unknown"], ~r/preset should be one of/},
          {[case_transform: :swapcase], ~r/case_transform should be one of/},
          {[words: 0], ~r/words should be a positive integer/},
          {[min_length: 8, max_length: 4], ~r/supported word length range/},
          {[min_length: 16, max_length: 18], ~r/supported word length range/},
          {[separator: 42], ~r/separator should be a string or nil/}
        ] do
      assert_raise ArgumentError, message, fn -> XKPassword.generate(options) end
    end
  end
end
