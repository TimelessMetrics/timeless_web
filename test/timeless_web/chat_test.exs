defmodule TimelessWeb.ChatTest do
  use TimelessWeb.DataCase, async: false

  alias TimelessWeb.Chat
  alias TimelessWeb.Chat.Message
  alias TimelessWeb.Repo

  import TimelessWeb.AccountsFixtures

  setup do
    TimelessWeb.RateLimiter.reset()
    :ok
  end

  test "creates a message and trims body" do
    user = user_fixture()

    assert {:ok, message} = Chat.create_message(user, %{body: "  hello builders  "})
    assert message.body == "hello builders"
    assert message.user.id == user.id
  end

  test "rejects blank messages" do
    user = user_fixture()

    assert {:error, changeset} = Chat.create_message(user, %{body: "   "})
    assert "can't be blank" in errors_on(changeset).body
  end

  test "returns the newest messages in chronological order" do
    user = user_fixture()
    now = DateTime.utc_now(:second)

    messages =
      for offset <- 1..45 do
        Repo.insert!(%Message{
          body: "message #{offset}",
          user_id: user.id,
          inserted_at: DateTime.add(now, offset, :second),
          updated_at: DateTime.add(now, offset, :second)
        })
      end

    recent = Chat.list_recent_messages(40)

    assert Enum.map(recent, & &1.id) == messages |> Enum.drop(5) |> Enum.map(& &1.id)
    refute Enum.any?(recent, &Map.has_key?(&1, :user))
    assert Enum.all?(recent, &is_binary(&1.formatted_inserted_at))
  end

  test "broadcasts a minimal display map" do
    user = user_fixture()
    Chat.subscribe()

    assert {:ok, message} = Chat.create_message(user, %{body: "small payload"})

    assert_receive {:message_created,
                    %{
                      id: id,
                      body: "small payload",
                      user_email: email,
                      formatted_inserted_at: formatted_inserted_at
                    }}

    assert id == message.id
    assert email == user.email
    assert is_binary(formatted_inserted_at)
  end

  test "rate limits repeated messages before a second insert" do
    user = user_fixture()

    assert {:ok, _message} = Chat.create_message(user, %{body: "first"})
    assert {:error, changeset} = Chat.create_message(user, %{body: "second"})
    assert "please wait before sending another message" in errors_on(changeset).body
    assert Repo.aggregate(Message, :count) == 1
  end
end
