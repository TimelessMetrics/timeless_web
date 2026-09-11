defmodule TimelessWebWeb.ChatLive do
  use TimelessWebWeb, :live_view

  alias TimelessWeb.Chat
  alias TimelessWeb.Chat.Message

  @impl true
  def mount(_params, _session, socket) do
    user = socket.assigns.current_scope.user

    if connected?(socket) do
      Chat.subscribe()
      if user.is_admin, do: Chat.track_admin(self(), user.id)
    end

    {:ok,
     socket
     |> assign(:current_user, user)
     |> stream(:messages, Chat.list_recent_messages())
     |> assign(:message_form, to_form(Chat.change_message(%Message{}), as: :message))}
  end

  @impl true
  def handle_event("send_message", %{"message" => message_params}, socket) do
    case Chat.create_message(socket.assigns.current_user, message_params) do
      {:ok, _message} ->
        {:noreply,
         assign(socket, :message_form, to_form(Chat.change_message(%Message{}), as: :message))}

      {:error, changeset} ->
        {:noreply, assign(socket, :message_form, to_form(changeset, as: :message))}
    end
  end

  @impl true
  def handle_info({:message_created, message}, socket) do
    {:noreply, stream_insert(socket, :messages, message, limit: -40)}
  end
end
