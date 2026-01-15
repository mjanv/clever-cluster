# Clever Cluster

## Introduction

This project is a proof of concept to prove that Clever Cloud Network Groups can be used to deployed a cluster of Erlang/Elixir nodes at scale. The goal is to deploy a fully functional Phoenix application that are clustered through Erlang nodes and communicating through Phoenix PubSub mechanisms. When connected to one of the deployed instances, one can see the other instances connected to the cluster and message passing happening (at scale, with a pinch of chaos and a fresh drink) in real-time.

## Requirements

- [x] A working Phoenix application with:
    - [x] no database, no Ecto, no mailer at application configuration
    - [x] Cluster management handled through Libcluster using Epmd strategy with Network Group DNS
    - [x] An unique Liveview page at / connecting to the PubSub topic called "global"
    - [x] the number and names of connected instances on the liveview
    - [x] the messages received from other connections/nodes
    - [x] the capacity to send messages from a connection/node from the liveview
    - [x] Deployed as Elixir releases with proper Erlang distribution configuration

- [x] A build chain tool to deploy applications on the Clever Cloud platform capable to:
    - [x] Deploy N instances of the same application
    - [x] Create a network group using clever ng CLI commands
    - [x] Deploy a new instance of the application and add it to the network group
    - [x] Deprovision an existing instance of the application and remove it from the network group
    - [x] Deprovision all existing instances

## Implementation

### Application Structure

The Phoenix application is located in the root directory and consists of:

- **Phoenix LiveView** (`lib/clever_cluster_web/live/cluster_live.ex`):
  - Real-time UI displaying connected nodes and messages
  - Subscribes to the "global" PubSub topic
  - Shows current node name and all connected cluster members
  - Provides a message sending interface
  - Displays all messages broadcast across the cluster

- **Libcluster Configuration** (`config/runtime.exs`):
  - Configured with **Epmd strategy** for node discovery using Network Group DNS
  - Reads `CLUSTER_HOSTS` environment variable with comma-separated node names
  - Example: `node1@10.101.0.2,node2@10.101.0.3,node3@10.101.0.4`
  - Uses Network Group's private networking for secure inter-node communication

- **Application Supervisor** (`lib/clever_cluster/application.ex`):
  - Starts Cluster.Supervisor as the first child process
  - Ensures cluster formation happens before other services

- **Release Configuration** (`rel/env.sh.eex`):
  - Configures Erlang distribution mode: `RELEASE_DISTRIBUTION=name`
  - Sets node name from `RELEASE_NODE` environment variable
  - Sets shared cookie from `RELEASE_COOKIE` for cluster authentication
  - Essential for proper Erlang node clustering in production

- **Mix Configuration** (`mix.exs`):
  - Custom `deploy.release` alias: `["assets.deploy", "release"]`
  - Ensures assets are built, minified, and digested before creating release
  - Required for proper static asset serving in production

### Deployment Script

The `deploy.sh` script provides complete cluster lifecycle management:

```bash
# Deploy a cluster with N instances (default: 3)
./deploy.sh deploy 5

# Add a new instance to existing cluster
./deploy.sh add

# List all deployed instances
./deploy.sh list

# Remove a specific instance
./deploy.sh remove clever-cluster-3

# Remove all instances
./deploy.sh remove-all
```

**Features:**
- Creates Elixir applications on Clever Cloud with appropriate environment variables
- Configures SECRET_KEY_BASE, PHX_SERVER, RELEASE_NODE, RELEASE_COOKIE, and CLUSTER_HOSTS
- Sets CC_MIX_BUILD_GOAL to `deploy.release` for proper asset building
- Sets CC_RUN_COMMAND to run as Elixir release for Erlang distribution
- Tracks deployed instances in `.deploy-config.json`
- Deploys application code to all instances via git push

**Note:** Network group creation is done via `clever ng create` CLI command. Member management uses `clever ng member add`.

### Local Development

```bash
mix deps.get
mix phx.server
```

Visit http://localhost:4000 to see the cluster interface.

### Testing Clustering Locally

To test clustering locally, start multiple nodes:

```bash
# Terminal 1
iex --name node1@127.0.0.1 --cookie cluster_cookie -S mix phx.server

# Terminal 2 (set different PORT)
PORT=4001 iex --name node2@127.0.0.1 --cookie cluster_cookie -S mix phx.server
```

Both instances should automatically discover each other via Libcluster's Epmd strategy and form a cluster. Messages sent from one instance will appear on all connected instances.

Note: For local development, you can also configure Libcluster with the Gossip strategy for automatic discovery via multicast, but production deployment on Clever Cloud uses Epmd with Network Group DNS.

## Deployment Guide

### Prerequisites

- Clever Cloud CLI installed and authenticated (`clever login`)
- Git repository initialized in project root

### Step-by-Step Deployment

1. **Deploy instances using the deployment script:**
   ```bash
   ./deploy.sh deploy 3
   ```

   This creates 3 Elixir applications on Clever Cloud with the following configuration:
   - `SECRET_KEY_BASE`: Generated unique secret for Phoenix
   - `PHX_SERVER=true`: Starts the Phoenix endpoint
   - `PHX_HOST`: Set to the application's cleverapps.io domain
   - `RELEASE_NODE`: Set to `clever_cluster@<network-group-ip>`
   - `RELEASE_COOKIE`: Shared secret for cluster authentication (generated once)
   - `CLUSTER_HOSTS`: Comma-separated list of all node addresses
   - `CC_MIX_BUILD_GOAL=deploy.release`: Builds assets and creates release
   - `CC_RUN_COMMAND=_build/prod/rel/clever_cluster/bin/clever_cluster start`: Runs as release

2. **Create a Network Group:**
   ```bash
   clever ng create clever-cluster --cidr 10.101.0.0/16
   ```

3. **Get application and network group IDs:**
   ```bash
   # List applications to get their IDs
   clever applications | grep clever-cluster

   # List network groups to get the ID
   clever ng list
   ```

4. **Add all applications to the network group:**
   ```bash
   clever ng member add <network-group-id> <app-id-1>
   clever ng member add <network-group-id> <app-id-2>
   clever ng member add <network-group-id> <app-id-3>
   ```

5. **Get internal network IPs for each instance:**
   ```bash
   clever ng member list <network-group-id>
   ```

   This shows each application with its assigned private IP (e.g., 10.101.0.2, 10.101.0.3, 10.101.0.4).

6. **Update CLUSTER_HOSTS environment variable for all instances:**
   ```bash
   # For each application, set CLUSTER_HOSTS with all nodes
   clever env set CLUSTER_HOSTS "clever_cluster@10.101.0.2,clever_cluster@10.101.0.3,clever_cluster@10.101.0.4" --app <app-id>
   ```

7. **Update RELEASE_NODE for each instance with its own IP:**
   ```bash
   clever env set RELEASE_NODE "clever_cluster@10.101.0.2" --app <app-id-1>
   clever env set RELEASE_NODE "clever_cluster@10.101.0.3" --app <app-id-2>
   clever env set RELEASE_NODE "clever_cluster@10.101.0.4" --app <app-id-3>
   ```

8. **Restart all instances to apply configuration:**
   ```bash
   clever restart --app <app-id-1>
   clever restart --app <app-id-2>
   clever restart --app <app-id-3>
   ```

9. **Verify clustering:**
   - Visit any instance URL (e.g., `https://app-<id>.cleverapps.io/`)
   - You should see all 3 nodes listed in "Connected Nodes"
   - Send a message from one instance and it should appear on all others in real-time

### Key Configuration Details

**Libcluster Configuration** (config/runtime.exs:10-19):
```elixir
config :libcluster,
  topologies: [
    clever_cluster: [
      strategy: Cluster.Strategy.Epmd,
      config: [
        hosts:
          System.get_env("CLUSTER_HOSTS", [])
          |> String.split(",")
          |> Enum.map(&String.to_atom/1)
      ]
    ]
  ]
```

**Release Environment** (rel/env.sh.eex):
```bash
export RELEASE_DISTRIBUTION=name
export RELEASE_NODE=${RELEASE_NODE:-clever_cluster@127.0.0.1}
export RELEASE_COOKIE=${RELEASE_COOKIE:-change_me_cookie}
```

**WebSocket Configuration** (config/runtime.exs:33-42):
```elixir
config :clever_cluster, CleverClusterWeb.Endpoint,
  url: [host: host, port: 443, scheme: "https"],
  check_origin: [
    "//#{host}",
    "//*.cleverapps.io"
  ],
  http: [ip: {0, 0, 0, 0, 0, 0, 0, 0}],
  secret_key_base: secret_key_base
```

The `check_origin` configuration is **critical** for LiveView WebSocket connections to work properly across different cleverapps.io domains.

### Troubleshooting

#### Issue: Nodes showing `nonode@nohost`

**Symptom:** LiveView shows current node as `nonode@nohost` instead of the configured name.

**Cause:** Application running with `mix phx.server` instead of as an Elixir release.

**Solution:**
- Ensure `CC_RUN_COMMAND` is set to `_build/prod/rel/clever_cluster/bin/clever_cluster start`
- Ensure `CC_MIX_BUILD_GOAL` is set to `deploy.release`
- Restart the application

#### Issue: Assets returning 404 errors

**Symptom:** Browser shows 404 errors for `app.css` and `app.js`.

**Cause:** Static assets weren't digested before creating the release.

**Solution:**
- Ensure the `deploy.release` mix alias exists: `["assets.deploy", "release"]`
- Ensure `CC_MIX_BUILD_GOAL=deploy.release` is set
- Redeploy the application

#### Issue: WebSocket connection failing (NS_BINDING_ABORTED)

**Symptom:** Browser console shows "NS_BINDING_ABORTED in loop" and LiveView falls back to long polling.

**Cause:** Missing `check_origin` configuration for WebSocket connections.

**Solution:** Add to config/runtime.exs in the production block:
```elixir
check_origin: [
  "//#{host}",
  "//*.cleverapps.io"
]
```

#### Issue: Nodes unable to connect to each other

**Symptom:** Only one node appears in "Connected Nodes" list.

**Cause:** Different `RELEASE_COOKIE` values on instances, or incorrect `CLUSTER_HOSTS` configuration.

**Solution:**
- Generate a single cookie: `openssl rand -base64 32`
- Set the same `RELEASE_COOKIE` on all instances
- Verify `CLUSTER_HOSTS` contains all node addresses with correct network group IPs
- Verify all applications are members of the same network group
- Restart all instances

## Resources 

### Elixir

- Phoenix Framework: https://hexdocs.pm/phoenix/overview.html
- Phoenix Channel: https://hexdocs.pm/phoenix/channels.html
- Create an application: https://hexdocs.pm/phoenix/up_and_running.html
- mix phx.new: https://hexdocs.pm/phx_new/1.8.3/Mix.Tasks.Phx.New.html
- Libcluster: https://hexdocs.pm/libcluster/readme.html
- Distributed Phoenix Chat: https://www.poeticoding.com/distributed-phoenix-chat-with-pubsub-pg2-adapter/

### Clever Cloud

- https://www.clever.cloud/developers/doc/quickstart/
- https://www.clever.cloud/developers/doc/applications/elixir/
- https://www.clever.cloud/developers/doc/administrate/scalability
- https://www.clever.cloud/developers/doc/develop/network-groups/
- https://www.clever.cloud/developers/doc/cli/network-groups/
