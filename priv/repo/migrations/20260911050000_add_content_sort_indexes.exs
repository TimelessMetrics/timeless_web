defmodule TimelessWeb.Repo.Migrations.AddContentSortIndexes do
  use Ecto.Migration

  def change do
    execute(
      "CREATE INDEX posts_featured_published_on_title_index " <>
        "ON posts (featured DESC, published_on DESC, title ASC)",
      "DROP INDEX posts_featured_published_on_title_index"
    )

    execute(
      "CREATE INDEX posts_published_on_title_index " <>
        "ON posts (published_on DESC, title ASC)",
      "DROP INDEX posts_published_on_title_index"
    )

    execute(
      "CREATE INDEX projects_featured_sort_order_name_index " <>
        "ON projects (featured DESC, sort_order ASC, name ASC)",
      "DROP INDEX projects_featured_sort_order_name_index"
    )
  end
end
