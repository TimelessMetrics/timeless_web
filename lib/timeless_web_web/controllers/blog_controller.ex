defmodule TimelessWebWeb.BlogController do
  use TimelessWebWeb, :controller

  alias TimelessWeb.Site

  def index(conn, params) do
    page = page_number(params)
    posts = Site.list_posts(page: page, page_size: 20, fetch_size: 21)

    render(conn, :index,
      posts: Enum.take(posts, 20),
      page: page,
      has_next_page: length(posts) > 20
    )
  end

  def show(conn, %{"slug" => slug}) do
    post = Site.get_post_by_slug!(slug)
    render_with_cache_validation(conn, post, :show, post: post)
  end

  defp render_with_cache_validation(conn, content, template, assigns) do
    etag = Site.content_etag(content, get_session(conn, :user_token))

    conn =
      conn
      |> put_resp_header("cache-control", "private, no-cache")
      |> put_resp_header("etag", etag)

    if etag in get_req_header(conn, "if-none-match") do
      send_resp(conn, :not_modified, "")
    else
      render(conn, template, assigns)
    end
  end

  defp page_number(%{"page" => value}) do
    case Integer.parse(value) do
      {page, ""} when page > 0 -> page
      _ -> 1
    end
  end

  defp page_number(_params), do: 1
end
