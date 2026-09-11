defmodule TimelessWebWeb.ContentControllerTest do
  use TimelessWebWeb.ConnCase

  alias TimelessWeb.Repo
  alias TimelessWeb.Site.Post

  test "blog show responses support conditional requests", %{conn: conn} do
    Repo.insert!(%Post{
      title: "Cached",
      slug: "cached",
      summary: "Summary",
      body_md: "# Cached body",
      published_on: ~D[2026-09-11]
    })

    conn = get(conn, ~p"/blog/cached")
    assert html_response(conn, 200) =~ "Cached body"
    assert get_resp_header(conn, "cache-control") == ["private, no-cache"]
    [etag] = get_resp_header(conn, "etag")

    conn = conn |> recycle() |> put_req_header("if-none-match", etag) |> get(~p"/blog/cached")
    assert response(conn, 304) == ""
  end
end
