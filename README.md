# AllRatesToday for Elixir

Official exchange rates from central banks and tax authorities, plus mid-market rates for 160+ currencies.

```elixir
{:allratestoday, "~> 1.0"}
```

## Official rates

```elixir
{:ok, ecb} = AllRatesToday.official_rates("ecb")
usd = Enum.find(ecb.rates, &(&1.quote == "USD"))
IO.puts("#{ecb.rate_date}: 1 EUR = #{usd.value} USD")
```

Some sources, such as HMRC, need an API key. See the [full list of sources](https://allratestoday.com/central-bank-rates-api/).

## Mid-market rates

These need an API key. [Get a free API key](https://allratestoday.com/register).

```elixir
{:ok, rate} = AllRatesToday.rate("USD", "EUR", api_key: "YOUR_API_KEY")
IO.puts(100 * rate.rate)
```

API errors return `{:error, %AllRatesToday.Error{}}` with the HTTP `status`.

If you show rates from the Open API on a public page, add a visible link to AllRatesToday. See the [terms](https://allratestoday.com/terms/#attribution).

MIT license. [API documentation](https://allratestoday.com/docs/)

<sub>AllRatesToday is a trading name of ALLRATESTODAY LIMITED, registered in England and Wales, company number 17660007.</sub>
