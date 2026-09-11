defmodule TimelessWebWeb.AdminProjectController do
  use TimelessWebWeb, :controller

  alias TimelessWeb.Site
  alias TimelessWeb.Site.Project

  def index(conn, params) do
    page = page_number(params)
    projects = Site.list_projects_for_admin(page: page, page_size: 50, fetch_size: 51)

    render(conn, :index,
      projects: Enum.take(projects, 50),
      page: page,
      has_next_page: length(projects) > 50
    )
  end

  def new(conn, _params) do
    changeset = Site.change_project(%Project{})
    render_form(conn, changeset, "New project", ~p"/admin/projects")
  end

  def create(conn, %{"project" => project_params}) do
    case Site.create_project(project_params) do
      {:ok, project} ->
        conn
        |> put_flash(:info, "Project created.")
        |> redirect(to: ~p"/projects/#{project.slug}")

      {:error, %Ecto.Changeset{} = changeset} ->
        render_form(conn, changeset, "New project", ~p"/admin/projects")
    end
  end

  def edit(conn, %{"id" => id}) do
    project = Site.get_project!(id)
    changeset = Site.change_project(project)

    render_form(conn, changeset, "Edit project", ~p"/admin/projects/#{project.id}",
      project: project
    )
  end

  def update(conn, %{"id" => id, "project" => project_params}) do
    project = Site.get_project!(id)

    case Site.update_project(project, project_params) do
      {:ok, project} ->
        conn
        |> put_flash(:info, "Project updated.")
        |> redirect(to: ~p"/projects/#{project.slug}")

      {:error, %Ecto.Changeset{} = changeset} ->
        render_form(conn, changeset, "Edit project", ~p"/admin/projects/#{project.id}",
          project: project
        )
    end
  end

  def delete(conn, %{"id" => id}) do
    project = Site.get_project!(id)
    {:ok, _project} = Site.delete_project(project)

    conn
    |> put_flash(:info, "Project deleted.")
    |> redirect(to: ~p"/admin/projects")
  end

  defp render_form(conn, changeset, page_title, action, extra_assigns \\ []) do
    conn
    |> assign(:page_title, page_title)
    |> render(
      :editor,
      Keyword.merge(
        [form: Phoenix.Component.to_form(changeset), action: action],
        extra_assigns
      )
    )
  end

  defp page_number(%{"page" => value}) do
    case Integer.parse(value) do
      {page, ""} when page > 0 -> page
      _ -> 1
    end
  end

  defp page_number(_params), do: 1
end
