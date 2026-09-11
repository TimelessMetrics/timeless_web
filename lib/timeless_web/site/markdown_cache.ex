defmodule TimelessWeb.Site.MarkdownCache do
  @moduledoc false

  use GenServer

  @table __MODULE__

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, [], name: __MODULE__)
  end

  def render(type, id, updated_at, markdown) do
    key = {type, id, updated_at, :crypto.hash(:sha256, markdown)}

    case :ets.lookup(@table, key) do
      [{^key, html}] ->
        html

      [] ->
        html =
          MDEx.to_html!(markdown,
            render: [unsafe: true],
            sanitize: MDEx.Document.default_sanitize_options()
          )

        GenServer.call(__MODULE__, {:store, key, html})
        html
    end
  end

  @impl true
  def init(_) do
    :ets.new(@table, [:named_table, :set, :protected, read_concurrency: true])
    {:ok, %{}}
  end

  @impl true
  def handle_call({:store, {type, id, _updated_at, _digest} = key, html}, _from, state) do
    :ets.match_delete(@table, {{type, id, :_, :_}, :_})
    :ets.insert(@table, {key, html})
    {:reply, html, state}
  end
end
