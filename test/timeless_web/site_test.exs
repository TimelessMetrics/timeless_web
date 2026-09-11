defmodule TimelessWeb.SiteTest do
  use TimelessWeb.DataCase

  alias TimelessWeb.Repo
  alias TimelessWeb.Site
  alias TimelessWeb.Site.{Post, Project}

  test "post listings are paginated and omit Markdown bodies" do
    for day <- 1..3 do
      Repo.insert!(%Post{
        title: "Post #{day}",
        slug: "post-#{day}",
        summary: "Summary",
        body_md: "# Body #{day}",
        published_on: ~D[2026-09-01] |> Date.add(day)
      })
    end

    assert [%Post{title: "Post 2", body_md: nil}] =
             Site.list_posts(page: 2, page_size: 1)
  end

  test "project listings are paginated and omit Markdown descriptions" do
    for order <- 1..3 do
      Repo.insert!(%Project{
        name: "Project #{order}",
        slug: "project-#{order}",
        tagline: "Tagline",
        summary: "Summary",
        description_md: "# Description #{order}",
        sort_order: order
      })
    end

    assert [%Project{name: "Project 2", description_md: nil}] =
             Site.list_projects(page: 2, page_size: 1)
  end

  test "Markdown rendering is sanitized and refreshed when content changes" do
    post = %Post{
      id: 123,
      updated_at: ~U[2026-09-11 12:00:00Z],
      body_md: "# Safe\n<script>alert('no')</script>"
    }

    html = Site.render_markdown(post)
    assert html =~ "<h1>Safe</h1>"
    refute html =~ "<script>"

    assert Site.render_markdown(%{post | body_md: "# Updated"}) =~ "<h1>Updated</h1>"
  end
end
