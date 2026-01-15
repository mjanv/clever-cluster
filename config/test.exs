import Config

config :clever_cluster, CleverClusterWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "YHQuGOiQ37/M4W8Gk4YtqGU5yunol8XFmJHRQZo3bpKWlbQTKaMFoIZCx3ZXJQ39",
  server: false

config :logger, level: :warning

config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  enable_expensive_runtime_checks: true

config :phoenix,
  sort_verified_routes_query_params: true
