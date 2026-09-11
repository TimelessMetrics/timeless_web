defmodule TimelessWeb.Chat do
  @moduledoc """
  Lightweight authenticated chat for builders using the Timeless site.
  """

  import Ecto.Query, warn: false

  alias TimelessWeb.Accounts.User
  alias TimelessWeb.Chat.Message
  alias TimelessWeb.RateLimiter
  alias TimelessWeb.Repo

  @topic "chat:lobby"
  @admin_presence_topic "chat:admins"
  @message_limits [{1, :timer.seconds(2)}, {20, :timer.minutes(1)}, {100, :timer.hours(1)}]

  def subscribe do
    Phoenix.PubSub.subscribe(TimelessWeb.PubSub, @topic)
  end

  def list_recent_messages(limit \\ 40) do
    from(message in Message,
      join: user in assoc(message, :user),
      order_by: [desc: message.inserted_at, desc: message.id],
      select: %{
        id: message.id,
        body: message.body,
        inserted_at: message.inserted_at,
        user_email: user.email
      }
    )
    |> limit(^limit)
    |> Repo.all()
    |> Enum.reverse()
    |> Enum.map(&format_message/1)
  end

  def change_message(%Message{} = message, attrs \\ %{}) do
    Message.changeset(message, attrs)
  end

  def create_message(%User{} = user, attrs) do
    changeset =
      %Message{}
      |> Message.changeset(attrs)
      |> Ecto.Changeset.put_assoc(:user, user)

    if changeset.valid? do
      case RateLimiter.check({:chat_message, user.id}, @message_limits) do
        :ok -> insert_and_broadcast(changeset, user)
        {:error, _retry_after_ms} -> {:error, rate_limited_changeset(changeset)}
      end
    else
      {:error, %{changeset | action: :insert}}
    end
  end

  def track_admin(pid, user_id) do
    TimelessWebWeb.Presence.track(pid, @admin_presence_topic, to_string(user_id), %{})
  end

  def admin_online? do
    TimelessWebWeb.Presence.list(@admin_presence_topic) != %{}
  end

  defp insert_and_broadcast(changeset, user) do
    case Repo.insert(changeset) do
      {:ok, message} ->
        display_message =
          message
          |> Map.take([:id, :body, :inserted_at])
          |> Map.put(:user_email, user.email)
          |> format_message()

        Phoenix.PubSub.broadcast(
          TimelessWeb.PubSub,
          @topic,
          {:message_created, display_message}
        )

        unless user.is_admin, do: TimelessWeb.Chat.Notifier.message_created(display_message)
        {:ok, %{message | user: user}}

      error ->
        error
    end
  end

  defp rate_limited_changeset(changeset) do
    changeset
    |> Ecto.Changeset.add_error(:body, "please wait before sending another message")
    |> Map.put(:action, :insert)
  end

  defp format_message(message) do
    Map.put(
      message,
      :formatted_inserted_at,
      Calendar.strftime(message.inserted_at, "%b %-d, %Y %H:%M")
    )
  end
end
