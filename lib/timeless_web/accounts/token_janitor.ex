defmodule TimelessWeb.Accounts.TokenJanitor do
  @moduledoc false

  use GenServer

  @cleanup_interval_ms :timer.hours(24)

  def start_link(_opts) do
    if Application.get_env(:timeless_web, :token_janitor_enabled, true) do
      GenServer.start_link(__MODULE__, [], name: __MODULE__)
    else
      :ignore
    end
  end

  @impl true
  def init(_) do
    send(self(), :cleanup)
    {:ok, %{}}
  end

  @impl true
  def handle_info(:cleanup, state) do
    TimelessWeb.Accounts.delete_expired_user_tokens()
    Process.send_after(self(), :cleanup, @cleanup_interval_ms)
    {:noreply, state}
  end
end
