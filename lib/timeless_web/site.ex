defmodule TimelessWeb.Site do
  @moduledoc """
  Public-facing content for the Timeless website.
  """

  import Ecto.Query, warn: false

  alias TimelessWeb.Repo
  alias TimelessWeb.Site.MarkdownCache
  alias TimelessWeb.Site.Post
  alias TimelessWeb.Site.Project

  @default_page_size 20
  @admin_page_size 50

  @post_list_fields [:id, :title, :slug, :summary, :published_on, :featured]
  @project_list_fields [
    :id,
    :name,
    :slug,
    :tagline,
    :summary,
    :repo_url,
    :docs_url,
    :product_url,
    :featured,
    :sort_order
  ]

  def list_posts_for_admin(opts \\ []) do
    Post
    |> order_by([post], desc: post.published_on, asc: post.title)
    |> select([post], struct(post, ^@post_list_fields))
    |> paginate(opts, @admin_page_size)
    |> Repo.all()
  end

  def list_posts(opts \\ []) do
    Post
    |> order_by([post], desc: post.featured, desc: post.published_on, asc: post.title)
    |> select([post], struct(post, ^@post_list_fields))
    |> paginate(opts, @default_page_size)
    |> Repo.all()
  end

  def recent_posts(limit \\ 3) do
    Post
    |> order_by([post], desc: post.featured, desc: post.published_on, asc: post.title)
    |> limit(^limit)
    |> select([post], struct(post, ^@post_list_fields))
    |> Repo.all()
  end

  def get_post_by_slug!(slug), do: Repo.get_by!(Post, slug: slug)
  def get_post!(id), do: Repo.get!(Post, id)

  def create_post(attrs) do
    %Post{}
    |> Post.changeset(attrs)
    |> Repo.insert()
  end

  def update_post(%Post{} = post, attrs) do
    post
    |> Post.changeset(attrs)
    |> Repo.update()
  end

  def delete_post(%Post{} = post), do: Repo.delete(post)

  def change_post(%Post{} = post, attrs \\ %{}) do
    Post.changeset(post, attrs)
  end

  def list_projects_for_admin(opts \\ []) do
    Project
    |> order_by([project], desc: project.featured, asc: project.sort_order, asc: project.name)
    |> select([project], struct(project, ^@project_list_fields))
    |> paginate(opts, @admin_page_size)
    |> Repo.all()
  end

  def list_projects(opts \\ []) do
    Project
    |> order_by([project], desc: project.featured, asc: project.sort_order, asc: project.name)
    |> select([project], struct(project, ^@project_list_fields))
    |> paginate(opts, @default_page_size)
    |> Repo.all()
  end

  def featured_projects(limit \\ 3) do
    Project
    |> order_by([project], desc: project.featured, asc: project.sort_order, asc: project.name)
    |> limit(^limit)
    |> select([project], struct(project, ^@project_list_fields))
    |> Repo.all()
  end

  def get_project_by_slug!(slug), do: Repo.get_by!(Project, slug: slug)
  def get_project!(id), do: Repo.get!(Project, id)

  def create_project(attrs) do
    %Project{}
    |> Project.changeset(attrs)
    |> Repo.insert()
  end

  def update_project(%Project{} = project, attrs) do
    project
    |> Project.changeset(attrs)
    |> Repo.update()
  end

  def delete_project(%Project{} = project), do: Repo.delete(project)

  def change_project(%Project{} = project, attrs \\ %{}) do
    Project.changeset(project, attrs)
  end

  def render_markdown(%Post{} = post) do
    MarkdownCache.render(:post, post.id, post.updated_at, post.body_md)
  end

  def render_markdown(%Project{} = project) do
    MarkdownCache.render(:project, project.id, project.updated_at, project.description_md)
  end

  def content_etag(content, viewer_variant \\ nil)

  def content_etag(%Post{} = post, viewer_variant) do
    build_content_etag(
      Post,
      Map.take(post, [:id, :title, :summary, :published_on, :featured, :body_md, :updated_at]),
      viewer_variant
    )
  end

  def content_etag(%Project{} = project, viewer_variant) do
    build_content_etag(
      Project,
      Map.take(project, [
        :id,
        :name,
        :tagline,
        :summary,
        :description_md,
        :repo_url,
        :docs_url,
        :product_url,
        :featured,
        :updated_at
      ]),
      viewer_variant
    )
  end

  defp build_content_etag(schema, fields, viewer_variant) do
    value = :erlang.term_to_binary({schema, fields, viewer_variant})
    ~s("#{Base.encode16(:crypto.hash(:sha256, value), case: :lower)}")
  end

  defp paginate(query, opts, default_page_size) do
    page = opts |> Keyword.get(:page, 1) |> max(1)
    page_size = opts |> Keyword.get(:page_size, default_page_size) |> min(100) |> max(1)
    fetch_size = opts |> Keyword.get(:fetch_size, page_size) |> min(101) |> max(1)

    query
    |> limit(^fetch_size)
    |> offset(^((page - 1) * page_size))
  end
end
