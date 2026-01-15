# Clever Cluster

## Introduction

This project is a proof of concept to prove that Clever Cloud Network Groups can be used to deployed a cluster of Erlang/Elixir nodes at scale. The goal is to deploy a fully functional Phoenix application that are clustered through Erlang nodes and communicating through Phoenix PubSub mechanisms. When connected to one of the deployed instances, one can see the other instances connected to the cluster and message passing happening (at scale, with a pinch of chaos and a fresh drink) in real-time.

## Requirements

- [ ] A working Phoenix application with:
    - [ ] no database, no Ecto, no mailer at application configuration
    - [ ] Cluster management handled through Libcluster as a full mesh
    - [ ] An unique Liveview page at / connecting to the PubSub topic called "global"
    - [ ] the number and names of connected instances on the liveview
    - [ ] the messages received from other connections/nodes
    - [ ] the capacity to send messages from a connection/node from the liveview

- [ ] A build chain tool to deploy applications on the Clever Cloud platform capable to:
    - [ ] Deploy N instances of the same application
    - [ ] Create a network group where the
    - [ ] Deploy a new instance of the application and add it to the network group
    - [ ] Deprovision an existing instance of the application and remove it from the network group
    - [ ] Deprovision all existing instances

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
