defmodule AllRatesTodayTest do
  use ExUnit.Case, async: true
  alias AllRatesToday.Error

  defp mock(status, body, key \\ "k") do
    me = self()

    adapter = fn req ->
      send(me, {:seen, URI.to_string(req.url), Req.Request.get_header(req, "authorization")})
      {req, Req.Response.new(status: status, body: body)}
    end

    [api_key: key, req_options: [adapter: adapter]]
  end

  test "rate" do
    body = [%{"rate" => 0.9, "source" => "USD", "target" => "EUR", "time" => "x"}]

    assert {:ok, %{rate: 0.9, target: "EUR"}} =
             AllRatesToday.rate("usd", " eur ", mock(200, body))

    assert_received {:seen, "https://allratestoday.com/api/v1/rates?source=USD&target=EUR",
                     ["Bearer k"]}
  end

  test "official paths" do
    body = %{"bank" => "hmrc", "rate_date" => "2026-12-01", "rates" => []}

    assert {:ok, %{rate_date: ~D[2026-12-01]}} =
             AllRatesToday.official_rates("HMRC", mock(200, body))

    assert_received {:seen, "https://allratestoday.com/api/v1/central-bank/hmrc/latest", _}
    assert {:ok, _} = AllRatesToday.official_rates("hmrc", mock(200, body, nil))
    assert_received {:seen, "https://allratestoday.com/api/open/central-bank/hmrc", []}
  end

  test "errors" do
    rate = &AllRatesToday.rate("USD", "EUR", mock(&1, &2))
    assert {:error, %Error{status: 502, message: "HTTP 502"}} = rate.(502, "<html>")
    assert {:error, %Error{status: 429, message: "Slow"}} = rate.(429, %{"error" => "Slow"})
    assert {:error, %Error{message: "No rate returned."}} = rate.(200, [])
    assert {:error, %Error{message: "The response" <> _}} = rate.(200, "<html>")
    assert {:error, %Error{}} = AllRatesToday.official_rates("ecb", mock(200, "<html>"))
  end

  test "bad input" do
    assert_raise ArgumentError, fn -> AllRatesToday.rate("USD", "EUR", []) end
    assert_raise ArgumentError, fn -> AllRatesToday.rate("US", "EUR", api_key: "k") end
    assert_raise ArgumentError, fn -> AllRatesToday.official_rates(" ") end
  end

  test "live" do
    assert {:ok, %{rates: rates}} = AllRatesToday.official_rates("ecb")
    assert Enum.find(rates, &(&1.quote == "USD")).value > 0
    assert {:error, %Error{status: 401}} = AllRatesToday.rate("USD", "EUR", api_key: "invalid")
  end
end
