defmodule TimelessWebWeb.BlogHTML do
  use TimelessWebWeb, :html

  def markdown(post) do
    Phoenix.HTML.raw(TimelessWeb.Site.render_markdown(post))
  end

  embed_templates "blog_html/*"
end
