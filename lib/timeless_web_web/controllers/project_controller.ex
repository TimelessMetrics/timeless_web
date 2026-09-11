defmodule TimelessWebWeb.ProjectController do
  use TimelessWebWeb, :controller

  alias TimelessWeb.Site

  def index(conn, params) do
    page = page_number(params)
    projects = Site.list_projects(page: page, page_size: 20, fetch_size: 21)

    render(conn, :index,
      projects: Enum.take(projects, 20),
      page: page,
      has_next_page: length(projects) > 20
    )
  end

  def show(conn, %{"slug" => slug}) do
    project = Site.get_project_by_slug!(slug)
    render_with_cache_validation(conn, project, :show, project: project)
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
