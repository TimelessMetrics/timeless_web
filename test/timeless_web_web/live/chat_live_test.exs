defmodule TimelessWebWeb.ChatLiveTest do
  use TimelessWebWeb.ConnCase, async: false

  import Phoenix.LiveViewTest
  import TimelessWeb.AccountsFixtures

  setup do
    TimelessWeb.RateLimiter.reset()
    :ok
  end

  test "guests are redirected to login", %{conn: conn} do
    assert {:error, {:redirect, %{to: "/users/log-in"}}} = live(conn, ~p"/chat")
  end

  test "authenticated users can post messages", %{conn: conn} do
    user = user_fixture()
    conn = log_in_user(conn, user)

    {:ok, view, html} = live(conn, ~p"/chat")

    assert html =~ "Community chat."
    assert html =~ user.email
    assert html =~ ~s(phx-update="stream")

    view
    |> form("#chat-message-form", message: %{body: "ship it"})
    |> render_submit()

    rendered = render(view)
    assert rendered =~ "ship it"
    assert rendered =~ user.email
  end
end
