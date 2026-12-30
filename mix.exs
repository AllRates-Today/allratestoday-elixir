defmodule AllRatesToday.MixProject do
  use Mix.Project

  @source "https://github.com/AllRates-Today/allratestoday-elixir"

  def project do
    [
      app: :allratestoday,
      version: "1.0.0",
      elixir: "~> 1.15",
      name: "AllRatesToday",
      description:
        "Official exchange rates from central banks and tax authorities, and mid-market rates",
      deps: [
        {:req, "~> 0.5"},
        {:ex_doc, "~> 0.34", only: :dev, runtime: false}
      ],
      docs: [main: "readme", extras: ["README.md"], source_url: @source],
      package: [
        licenses: ["MIT"],
        files: ~w(lib mix.exs README.md LICENSE),
        links: %{"Website" => "https://allratestoday.com", "GitHub" => @source}
      ]
    ]
  end

  def application, do: [extra_applications: [:logger]]
end
