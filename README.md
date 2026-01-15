# Clever Cluster - Distributed Phoenix Application

A proof of concept demonstrating Erlang/Elixir node clustering at scale using Clever Cloud Network Groups. This Phoenix application forms a distributed cluster where all nodes communicate via Phoenix PubSub, allowing real-time message broadcasting across all instances.

## Features

- **No Database Required**: Lightweight Phoenix application without Ecto or database dependencies
- **Libcluster Integration**: Automatic node discovery using Gossip strategy for full mesh clustering
- **Real-time LiveView**: Interactive UI displaying cluster status and message broadcasting
- **PubSub Communication**: Global message passing across all connected nodes
- **Deployment Automation**: Complete deployment script for Clever Cloud

## Quick Start

### Local Development

```bash
# Install dependencies
mix deps.get

# Start the server
mix phx.server
```

Visit [http://localhost:4000](http://localhost:4000) to see the cluster interface.

### Testing Cluster Locally

Start multiple nodes with different ports:

```bash
# Terminal 1
iex --name node1@127.0.0.1 --cookie cluster_cookie -S mix phx.server

# Terminal 2
PORT=4001 iex --name node2@127.0.0.1 --cookie cluster_cookie -S mix phx.server

# Terminal 3
PORT=4002 iex --name node3@127.0.0.1 --cookie cluster_cookie -S mix phx.server
```

All nodes will automatically discover each other and form a cluster. Send messages from any node and watch them appear on all connected instances in real-time.

## Deployment to Clever Cloud

### Prerequisites

- Clever Cloud account and organization
- [clever-tools](https://github.com/CleverCloud/clever-tools) installed and configured
- Logged in via `clever login`

### Deploy a Cluster

```bash
# Deploy 5 instances
./deploy.sh deploy 5

# List all instances
./deploy.sh list

# Add another instance
./deploy.sh add

# Remove a specific instance
./deploy.sh remove clever-cluster-3

# Remove all instances
./deploy.sh remove-all
```

### Network Group Setup

After deploying instances, manually configure the Network Group:

1. Go to Clever Cloud Console
2. Create a Network Group
3. Add all deployed instances to the Network Group
4. Instances will discover each other via Libcluster once they're on the same network

## Architecture

### Components

- **ClusterLive** (`lib/clever_cluster_web/live/cluster_live.ex`): Phoenix LiveView handling real-time UI
- **Libcluster**: Manages automatic node discovery and cluster formation
- **Phoenix PubSub**: Enables message broadcasting across all nodes
- **Deploy Script** (`deploy.sh`): Automates Clever Cloud deployments

### How It Works

1. Each instance starts with Libcluster supervisor
2. Libcluster uses Gossip strategy to discover other nodes via multicast
3. Nodes form a distributed Erlang cluster automatically
4. LiveView subscribes to "global" PubSub topic on mount
5. Messages are broadcast to all nodes via Phoenix.PubSub
6. All connected LiveView instances receive and display messages in real-time

## Environment Variables

Required for Clever Cloud deployment:

- `SECRET_KEY_BASE`: Phoenix secret key (generated automatically by deploy script)
- `PHX_SERVER`: Set to `true` to start the server
- `PHX_HOST`: The public hostname of the application
- `CC_ELIXIR_VERSION`: Elixir version (1.19)
- `RELEASE_NODE`: Full node name (e.g., `clever-cluster-1@clever-cluster-1.cleverapps.io`)
- `RELEASE_COOKIE`: Shared secret for Erlang distribution (auto-generated)

## Learn More

- [Phoenix Framework](https://www.phoenixframework.org/)
- [Libcluster Documentation](https://hexdocs.pm/libcluster/readme.html)
- [Phoenix PubSub](https://hexdocs.pm/phoenix_pubsub/Phoenix.PubSub.html)
- [Clever Cloud Documentation](https://www.clever.cloud/developers/doc/)
- [Clever Cloud Network Groups](https://www.clever.cloud/developers/doc/develop/network-groups/)
