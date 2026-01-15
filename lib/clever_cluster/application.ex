defmodule CleverCluster.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    topologies = Application.get_env(:libcluster, :topologies, [])

    children = [
      {Cluster.Supervisor, [topologies, [name: CleverCluster.ClusterSupervisor]]},
      CleverClusterWeb.Telemetry,
      {DNSCluster, query: Application.get_env(:clever_cluster, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: CleverCluster.PubSub},
      CleverClusterWeb.Endpoint
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: CleverCluster.Supervisor)
  end

  @impl true
  def config_change(changed, _new, removed) do
    CleverClusterWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
