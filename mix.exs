defmodule XKPassword.MixProject do
  use Mix.Project

  @source_url "https://github.com/ziyan-junaideen/ex_xkpassword"

  def project do
    [
      app: :xkpassword,
      version: "0.1.0",
      elixir: "~> 1.17",
      description: "Generate memorable, word-based passwords in Elixir or from the command line.",
      package: [licenses: ["MIT"], links: %{"GitHub" => @source_url}],
      docs: [main: "readme", extras: ["README.md"], source_url: @source_url, source_ref: "main"],
      escript: [main_module: XKPassword.CLI, name: "xkpassword"],
      deps: [
        {:yaml_elixir, "~> 2.13"},
        {:ex_doc, "~> 0.40.5", only: :dev, runtime: false}
      ]
    ]
  end

  def application do
    [extra_applications: [:crypto]]
  end
end
