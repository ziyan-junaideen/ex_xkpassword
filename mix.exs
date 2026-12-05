defmodule XKPassword.MixProject do
  use Mix.Project

  def project do
    [
      app: :xkpassword,
      version: "0.1.0",
      elixir: "~> 1.17",
      escript: [main_module: XKPassword.CLI, name: "xkpassword"],
      deps: [{:yaml_elixir, "~> 2.13"}]
    ]
  end

  def application do
    [extra_applications: [:crypto]]
  end
end
