defmodule TimelessWeb.Chat.Notifier do
  @moduledoc """
  Buffers chat messages while no admin is present and delivers bounded digests
  without blocking the notifier process.
  """

  use GenServer

  alias TimelessWeb.Accounts.UserNotifier
  alias TimelessWeb.Chat

  @admin_email "mark.cotner@diablodata.com"
  @digest_delay_ms :timer.minutes(2)
  @max_wait_ms :timer.minutes(10)
  @max_buffer_size 100

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, [], name: __MODULE__)
  end

  @doc "Call when a new chat message is created by a non-admin."
  def message_created(message) do
    GenServer.cast(__MODULE__, {:message, compact(message)})
  end

  @impl true
  def init(_) do
    {:ok, empty_state()}
  end

  @impl true
  def handle_cast({:message, message}, state) do
    if Chat.admin_online?() do
      {:noreply, clear(state)}
    else
      state = enqueue(state, message)

      if state.count >= @max_buffer_size do
        {:noreply, deliver(state)}
      else
        {:noreply, state}
      end
    end
  end

  @impl true
  def handle_info({:send_digest, kind, tag}, state) do
    if current_timer?(state, kind, tag) do
      if Chat.admin_online?(), do: {:noreply, clear(state)}, else: {:noreply, deliver(state)}
    else
      {:noreply, state}
    end
  end

  def handle_info(_message, state), do: {:noreply, state}

  defp empty_state do
    %{buffer: [], count: 0, quiet_timer: nil, max_timer: nil}
  end

  defp enqueue(state, message) do
    cancel_timer(state.quiet_timer)
    quiet_timer = schedule(:quiet, @digest_delay_ms)
    max_timer = state.max_timer || schedule(:max_wait, @max_wait_ms)

    %{
      state
      | buffer: [message | state.buffer],
        count: state.count + 1,
        quiet_timer: quiet_timer,
        max_timer: max_timer
    }
  end

  defp deliver(%{buffer: []} = state), do: clear(state)

  defp deliver(state) do
    messages = Enum.reverse(state.buffer)

    Task.Supervisor.start_child(TimelessWeb.TaskSupervisor, fn ->
      send_digest_email(messages)
    end)

    clear(state)
  end

  defp clear(state) do
    cancel_timer(state.quiet_timer)
    cancel_timer(state.max_timer)
    empty_state()
  end

  defp schedule(kind, delay) do
    tag = make_ref()
    timer = Process.send_after(self(), {:send_digest, kind, tag}, delay)
    {timer, tag}
  end

  defp current_timer?(state, :quiet, tag), do: timer_tag(state.quiet_timer) == tag
  defp current_timer?(state, :max_wait, tag), do: timer_tag(state.max_timer) == tag
  defp current_timer?(_state, _kind, _tag), do: false

  defp timer_tag({_timer, tag}), do: tag
  defp timer_tag(nil), do: nil

  defp cancel_timer(nil), do: :ok
  defp cancel_timer({timer, _tag}), do: Process.cancel_timer(timer)

  defp compact(message) do
    Map.take(message, [:body, :formatted_inserted_at, :user_email])
  end

  defp send_digest_email(messages) do
    body =
      messages
      |> Enum.map_join("\n", fn message ->
        "  [#{message.formatted_inserted_at}] #{message.user_email}: #{message.body}"
      end)

    UserNotifier.deliver_chat_digest(@admin_email, length(messages), body)
  end
end
