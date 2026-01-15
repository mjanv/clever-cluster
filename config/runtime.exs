import Config

if System.get_env("PHX_SERVER") do
  config :clever_cluster, CleverClusterWeb.Endpoint, server: true
end

config :clever_cluster, CleverClusterWeb.Endpoint,
  http: [port: String.to_integer(System.get_env("PORT", "4000"))]

config :libcluster,
  topologies: [
    clever_cluster: [
      strategy: Cluster.Strategy.Epmd,
      config: [
        hosts:
          (System.get_env("CLUSTER_HOSTS") || [])
          |> String.split(",")
          |> Enum.map(&String.to_atom/1)
      ]
    ]
  ]

if config_env() == :prod do
  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  host = System.get_env("PHX_HOST") || "example.com"

  config :clever_cluster, :dns_cluster_query, System.get_env("DNS_CLUSTER_QUERY")

  config :clever_cluster, CleverClusterWeb.Endpoint,
    url: [host: host, port: 443, scheme: "https"],
    check_origin: [
      "//#{host}",
      "//*.cleverapps.io"
    ],
    http: [
      ip: {0, 0, 0, 0, 0, 0, 0, 0}
    ],
    secret_key_base: secret_key_base
end
