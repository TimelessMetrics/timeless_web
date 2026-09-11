defmodule TimelessWeb.Chat.NotifierTest do
  use ExUnit.Case, async: false

  alias TimelessWeb.Chat
  alias TimelessWeb.Chat.Notifier

  test "Presence remains online until the final admin process exits" do
    first = admin_process()
    second = admin_process()

    assert {:ok, _} = Chat.track_admin(first, 1)
    assert {:ok, _} = Chat.track_admin(second, 1)
    assert Chat.admin_online?()

    stop(first)
    assert eventually(&Chat.admin_online?/0)

    stop(second)
    assert eventually(fn -> not Chat.admin_online?() end)
  end

  test "notification buffers are capped and flush without blocking the server" do
    reset_notifier()

    message = %{
      body: "hello",
      formatted_inserted_at: "Sep 11, 2026 12:00",
      user_email: "builder@example.com"
    }

    for _ <- 1..100, do: Notifier.message_created(message)

    state = :sys.get_state(Notifier)
    assert state.count == 0
    assert state.buffer == []
    assert Process.alive?(Process.whereis(Notifier))
  end

  test "new messages reset the quiet timer but not the maximum wait" do
    reset_notifier()
    message = message()

    Notifier.message_created(message)
    first = :sys.get_state(Notifier)
    Notifier.message_created(message)
    second = :sys.get_state(Notifier)

    assert first.max_timer == second.max_timer
    refute first.quiet_timer == second.quiet_timer
    assert second.count == 2
    reset_notifier()
  end

  defp admin_process do
    spawn(fn -> Process.sleep(:infinity) end)
  end

  defp stop(pid) do
    ref = Process.monitor(pid)
    Process.exit(pid, :kill)
    assert_receive {:DOWN, ^ref, :process, ^pid, :killed}
  end

  defp message do
    %{
      body: "hello",
      formatted_inserted_at: "Sep 11, 2026 12:00",
      user_email: "builder@example.com"
    }
  end

  defp reset_notifier do
    :sys.replace_state(Notifier, fn state ->
      Enum.each([state.quiet_timer, state.max_timer], fn
        {timer, _tag} -> Process.cancel_timer(timer)
        nil -> :ok
      end)

      %{buffer: [], count: 0, quiet_timer: nil, max_timer: nil}
    end)
  end

  defp eventually(fun, attempts \\ 20)
  defp eventually(fun, 0), do: fun.()

  defp eventually(fun, attempts) do
    if fun.() do
      true
    else
      Process.sleep(10)
      eventually(fun, attempts - 1)
    end
  end
end
