defmodule AllRatesToday do
  @moduledoc """
  Client for the AllRatesToday exchange rate API.

  Every function takes these options:

    * `:api_key` - needed for mid-market rates and for some official sources
    * `:req_options` - extra options for `Req.new/1`
  """

  defmodule Error do
    @moduledoc "The API answered with an error. `status` is the HTTP status code."
    defexception [:status, :message]
    @type t :: %__MODULE__{status: integer() | nil, message: String.t()}
  end

  @typedoc "1 unit of `base` equals `value` units of `quote`."
  @type official_rate :: %{base: String.t(), quote: String.t(), type: String.t(), value: number()}
  @type official_table :: %{
          bank: String.t(),
          rate_date: Date.t(),
          stale: boolean(),
          rates: [official_rate()]
        }
  @typedoc "1 unit of `source` equals `rate` units of `target`."
  @type market_rate :: %{
          source: String.t(),
          target: String.t(),
          rate: number(),
          time: String.t()
        }

  @doc """
  Gets the latest official table of a central bank or tax authority.

      {:ok, table} = AllRatesToday.official_rates("ecb")
  """
  @spec official_rates(String.t(), keyword()) :: {:ok, official_table()} | {:error, Exception.t()}
  def official_rates(bank, opts \\ []) do
    code = bank |> String.trim() |> String.downcase()
    if code == "", do: raise(ArgumentError, "bank code is required")
    code = URI.encode(code, &URI.char_unreserved?/1)

    path =
      if opts[:api_key],
        do: "/api/v1/central-bank/#{code}/latest",
        else: "/api/open/central-bank/#{code}"

    with {:ok, %{"bank" => bank, "rate_date" => date} = body} <- get(path, [], opts) do
      {:ok,
       %{
         bank: bank,
         rate_date: Date.from_iso8601!(date),
         stale: body["stale"] == true,
         rates:
           for r <- body["rates"] || [] do
             %{base: r["base"], quote: r["quote"], type: r["type"], value: r["value"]}
           end
       }}
    else
      {:error, _} = error -> error
      {:ok, _} -> unreadable()
    end
  end

  @doc """
  Gets mid-market rates to a list of targets, or to all currencies when the list is empty.

      {:ok, rates} = AllRatesToday.rates("USD", ["EUR", "GBP"], api_key: key)
  """
  @spec rates(String.t(), [String.t()], keyword()) ::
          {:ok, [market_rate()]} | {:error, Exception.t()}
  def rates(source, targets \\ [], opts) do
    params = [source: code!(source)]

    params =
      if targets == [],
        do: params,
        else: params ++ [target: Enum.map_join(targets, ",", &code!/1)]

    unless opts[:api_key] do
      raise ArgumentError,
            "mid-market rates need an API key. Get a free API key at https://allratestoday.com/register"
    end

    case get("/api/v1/rates", params, opts) do
      {:ok, list} when is_list(list) ->
        {:ok,
         for r <- list do
           %{source: r["source"], target: r["target"], rate: r["rate"], time: r["time"]}
         end}

      {:ok, _} ->
        unreadable()

      error ->
        error
    end
  end

  @doc "Gets one mid-market rate."
  @spec rate(String.t(), String.t(), keyword()) :: {:ok, market_rate()} | {:error, Exception.t()}
  def rate(source, target, opts) do
    case rates(source, [target], opts) do
      {:ok, [rate | _]} -> {:ok, rate}
      {:ok, []} -> {:error, %Error{status: 200, message: "No rate returned."}}
      error -> error
    end
  end

  defp code!(value) do
    code = value |> String.trim() |> String.upcase()

    if code =~ ~r/\A[A-Z]{3}\z/,
      do: code,
      else: raise(ArgumentError, "use a 3-letter currency code")
  end

  defp get(path, params, opts) do
    auth = if key = opts[:api_key], do: {:bearer, key}

    [base_url: "https://allratestoday.com", url: path, params: params, auth: auth, retry: false]
    |> Keyword.merge(opts[:req_options] || [])
    |> Req.new()
    |> Req.get()
    |> case do
      {:ok, %{status: s, body: body}} when s in 200..299 -> {:ok, body}
      {:ok, %{status: s, body: body}} -> {:error, %Error{status: s, message: error_text(body, s)}}
      {:error, _} = error -> error
    end
  end

  defp unreadable, do: {:error, %Error{status: 200, message: "The response could not be read."}}

  defp error_text(%{"message" => m}, _) when is_binary(m), do: m
  defp error_text(%{"error" => m}, _) when is_binary(m), do: m
  defp error_text(_, status), do: "HTTP #{status}"
end
