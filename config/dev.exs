import Config

config :clever_cluster, CleverClusterWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "Rrmn7FlpyaXjiIwh3XSjqllLdr4RpkAZ45SllRHkd17d+wmK5HAxNf2J+stBgZ89",
  watchers: [
    esbuild: {Esbuild, :install_and_run, [:clever_cluster, ~w(--sourcemap=inline --watch)]},
    tailwind: {Tailwind, :install_and_run, [:clever_cluster, ~w(--watch)]}
  ]

config :clever_cluster, CleverClusterWeb.Endpoint,
  live_reload: [
    web_console_logger: true,
    patterns: [
      # Static assets, except user uploads
      ~r"priv/static/(?!uploads/).*\.(js|css|png|jpeg|jpg|gif|svg)$",
      # Gettext translations
      ~r"priv/gettext/.*\.po$",
      # Router, Controllers, LiveViews and LiveComponents
      ~r"lib/clever_cluster_web/router\.ex$",
      ~r"lib/clever_cluster_web/(controllers|live|components)/.*\.(ex|heex)$"
    ]
  ]

config :clever_cluster, dev_routes: true

config :logger, :default_formatter, format: "[$level] $message\n"

config :phoenix, :stacktrace_depth, 20

config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  debug_heex_annotations: true,
  debug_attributes: true,
  enable_expensive_runtime_checks: true
