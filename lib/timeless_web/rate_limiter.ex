defmodule TimelessWeb.RateLimiter do
  @moduledoc """
  Small in-memory fixed-window rate limiter for a single application instance.

  A check may include several windows, allowing callers to enforce both burst
  and sustained limits with one atomic operation.
  """

  use GenServer

  @cleanup_interval_ms :timer.minutes(10)

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, [], name: __MODULE__)
  end

  @doc """
  Checks and increments all limits for `key`.

  Rules are `{maximum_requests, window_in_milliseconds}` tuples. Returns
  `{:error, retry_after_ms}` without incrementing any rule when one is full.
  """
  def check(key, rules) when is_list(rules) do
    GenServer.call(__MODULE__, {:check, key, rules})
  end

  @doc false
  def reset do
    GenServer.call(__MODULE__, :reset)
  end

  @impl true
  def init(_) do
    schedule_cleanup()
    {:ok, %{windows: %{}}}
  end

  @impl true
  def handle_call({:check, key, rules}, _from, state) do
    now = System.monotonic_time(:millisecond)

    windows =
      Map.new(rules, fn {limit, window_ms} ->
        entry_key = {key, window_ms}
        entry = current_entry(state.windows[entry_key], now, window_ms)
        {entry_key, {limit, window_ms, entry}}
      end)

    case retry_after(windows, now) do
      nil ->
        updated =
          Enum.reduce(windows, state.windows, fn {entry_key, {_limit, _window_ms, entry}}, acc ->
            Map.put(acc, entry_key, %{entry | count: entry.count + 1, touched_at: now})
          end)

        {:reply, :ok, %{state | windows: updated}}

      retry_after_ms ->
        {:reply, {:error, retry_after_ms}, state}
    end
  end

  def handle_call(:reset, _from, state) do
    {:reply, :ok, %{state | windows: %{}}}
  end

  @impl true
  def handle_info(:cleanup, state) do
    now = System.monotonic_time(:millisecond)

    windows =
      Map.reject(state.windows, fn {{_key, window_ms}, entry} ->
        now - entry.touched_at >= window_ms
      end)

    schedule_cleanup()
    {:noreply, %{state | windows: windows}}
  end

  defp current_entry(nil, now, _window_ms), do: %{started_at: now, count: 0, touched_at: now}

  defp current_entry(entry, now, window_ms) do
    if now - entry.started_at >= window_ms do
      %{started_at: now, count: 0, touched_at: now}
    else
      entry
    end
  end

  defp retry_after(windows, now) do
    windows
    |> Enum.flat_map(fn {_entry_key, {limit, window_ms, entry}} ->
      if entry.count >= limit do
        [max(window_ms - (now - entry.started_at), 1)]
      else
        []
      end
    end)
    |> Enum.max(fn -> nil end)
  end

  defp schedule_cleanup do
    Process.send_after(self(), :cleanup, @cleanup_interval_ms)
  end
end
