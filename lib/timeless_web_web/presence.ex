defmodule TimelessWebWeb.Presence do
  @moduledoc false

  use Phoenix.Presence,
    otp_app: :timeless_web,
    pubsub_server: TimelessWeb.PubSub
end
