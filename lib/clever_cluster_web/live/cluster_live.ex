defmodule CleverClusterWeb.ClusterLive do
  use CleverClusterWeb, :live_view

  @topic "global"

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket) do
      Phoenix.PubSub.subscribe(CleverCluster.PubSub, @topic)
      Process.send_after(self(), :node, 5_000)
    end

    socket =
      socket
      |> assign(:messages, [])
      |> assign(:message, "")
      |> assign(:nodes, [node() | Node.list()])
      |> assign(:current_node, node())

    {:ok, socket}
  end

  @impl true
  def handle_event("send_message", %{"message" => message}, socket) do
    msg = %{content: message, node: node(), timestamp: DateTime.utc_now()}
    Phoenix.PubSub.broadcast(CleverCluster.PubSub, @topic, {:message, msg})

    {:noreply, assign(socket, :message, "")}
  end

  @impl true
  def handle_event("update_message", %{"message" => message}, socket) do
    {:noreply, assign(socket, :message, message)}
  end

  @impl true
  def handle_info({:message, msg}, socket) do
    {:noreply, assign(socket, :messages, [msg | socket.assigns.messages])}
  end

  @impl true
  def handle_info(:node, socket) do
    Process.send_after(self(), :node, 5_000)
    {:noreply, assign(socket, :nodes, [node() | Node.list()])}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-gray-100 py-8 px-4">
      <div class="max-w-6xl mx-auto">
        <div class="bg-white rounded-lg shadow-lg p-6 mb-6">
          <h1 class="text-3xl font-bold text-gray-900 mb-2">Clever Cluster</h1>
          <p class="text-gray-600">Distributed Phoenix Application Demo</p>
        </div>

        <div class="grid grid-cols-1 md:grid-cols-3 gap-6 mb-6">
          <div class="bg-white rounded-lg shadow p-6">
            <h2 class="text-xl font-semibold text-gray-800 mb-4">Current Node</h2>
            <p class="font-mono text-sm text-blue-600 break-all">{@current_node}</p>
          </div>

          <div class="bg-white rounded-lg shadow p-6 md:col-span-2">
            <h2 class="text-xl font-semibold text-gray-800 mb-4">
              Connected Nodes ({length(@nodes)})
            </h2>
            <div class="space-y-2">
              <%= if @nodes == [] do %>
                <p class="text-gray-500 italic">No other nodes connected</p>
              <% else %>
                <%= for node <- @nodes do %>
                  <div class="font-mono text-sm bg-gray-50 p-2 rounded break-all">
                    {node}
                  </div>
                <% end %>
              <% end %>
            </div>
          </div>
        </div>

        <div class="bg-white rounded-lg shadow p-6">
          <h2 class="text-xl font-semibold text-gray-800 mb-4">Send Message</h2>
          <form phx-submit="send_message" class="mb-6">
            <div class="flex gap-2">
              <input
                type="text"
                name="message"
                value={@message}
                phx-change="update_message"
                placeholder="Type your message..."
                class="flex-1 px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-blue-500 focus:border-transparent"
              />
              <button
                type="submit"
                class="px-6 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-blue-500 focus:ring-offset-2"
              >
                Send
              </button>
            </div>
          </form>

          <h2 class="text-xl font-semibold text-gray-800 mb-4">
            Messages ({length(@messages)})
          </h2>
          <div class="space-y-3 max-h-96 overflow-y-auto">
            <%= if @messages == [] do %>
              <p class="text-gray-500 italic">No messages yet. Send one to get started!</p>
            <% else %>
              <%= for msg <- @messages do %>
                <div class="bg-gray-50 p-4 rounded-lg">
                  <div class="flex justify-between items-start mb-2">
                    <span class="font-mono text-xs text-gray-600 break-all">{msg.node}</span>
                    <span class="text-xs text-gray-500">
                      {Calendar.strftime(msg.timestamp, "%H:%M:%S")}
                    </span>
                  </div>
                  <p class="text-gray-800">{msg.content}</p>
                </div>
              <% end %>
            <% end %>
          </div>
        </div>
      </div>
    </div>
    """
  end
end
