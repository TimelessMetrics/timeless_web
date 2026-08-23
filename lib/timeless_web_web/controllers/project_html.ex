defmodule TimelessWebWeb.ProjectHTML do
  use TimelessWebWeb, :html

  # Raw HTML in a page renders (as Earmark allowed) but sanitized, so a
  # compromised admin account cannot store markup that scripts the reader.
  def markdown(text) do
    Phoenix.HTML.raw(
      MDEx.to_html!(text, render: [unsafe: true], sanitize: MDEx.default_sanitize_options())
    )
  end

  def project_tone("timeless-phoenix"), do: "project-pill-azure"
  def project_tone("timeless-stack"), do: "project-pill-violet"
  def project_tone("timeless-metrics"), do: "project-pill-teal"
  def project_tone("timeless-logs"), do: "project-pill-coral"
  def project_tone("timeless-traces"), do: "project-pill-violet"
  def project_tone(_slug), do: "project-pill-neutral"

  embed_templates "project_html/*"
end
