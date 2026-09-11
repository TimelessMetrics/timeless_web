defmodule TimelessWebWeb.RateLimitTest do
  use TimelessWebWeb.ConnCase, async: false

  alias TimelessWeb.RateLimiter
  alias TimelessWebWeb.RateLimit

  setup do
    RateLimiter.reset()
    :ok
  end

  test "halts over-limit requests with retry metadata", %{conn: conn} do
    opts = RateLimit.init(bucket: :test, rules: [{1, :timer.minutes(1)}])
    conn = %{conn | method: "POST"}

    refute RateLimit.call(conn, opts).halted

    limited = RateLimit.call(conn, opts)
    assert limited.halted
    assert limited.status == 429
    assert get_resp_header(limited, "retry-after") != []
  end
end
