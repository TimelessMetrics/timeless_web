defmodule TimelessWebWeb.RateLimit do
  @moduledoc false

  import Plug.Conn

  alias TimelessWeb.RateLimiter

  def init(opts) do
    %{
      bucket: Keyword.fetch!(opts, :bucket),
      rules: Keyword.fetch!(opts, :rules),
      methods: opts |> Keyword.get(:methods, ["POST"]) |> MapSet.new()
    }
  end

  def call(conn, %{methods: methods} = opts) do
    if MapSet.member?(methods, conn.method) do
      check_limit(conn, opts)
    else
      conn
    end
  end

  defp check_limit(conn, %{bucket: bucket, rules: rules}) do
    key = {bucket, client_identifier(conn)}

    case RateLimiter.check(key, rules) do
      :ok ->
        conn

      {:error, retry_after_ms} ->
        conn
        |> put_resp_header("retry-after", Integer.to_string(ceil(retry_after_ms / 1_000)))
        |> send_resp(:too_many_requests, "Too many requests. Please try again later.")
        |> halt()
    end
  end

  # The production endpoint is only reachable through its local reverse proxy.
  # Taking the last X-Forwarded-For hop prevents a client-supplied leading value
  # from changing the key if a proxy appends rather than replaces the header.
  defp client_identifier(conn) do
    case get_req_header(conn, "x-forwarded-for") do
      [forwarded_for | _] ->
        forwarded_for
        |> String.split(",")
        |> List.last()
        |> String.trim()

      [] ->
        conn.remote_ip |> :inet.ntoa() |> to_string()
    end
  end
end
