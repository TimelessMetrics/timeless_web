defmodule TimelessWebWeb.BlogHTML do
  use TimelessWebWeb, :html

  # Raw HTML in a post renders (as Earmark allowed) but sanitized, so a
  # compromised admin account cannot store markup that scripts the reader.
  def markdown(text) do
    Phoenix.HTML.raw(
      MDEx.to_html!(text, render: [unsafe: true], sanitize: MDEx.default_sanitize_options())
    )
  end

  embed_templates "blog_html/*"
end
