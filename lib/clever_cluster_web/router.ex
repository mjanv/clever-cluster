defmodule CleverClusterWeb.Router do
  use CleverClusterWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {CleverClusterWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", CleverClusterWeb do
    pipe_through :browser

    live "/", ClusterLive
  end

  if Application.compile_env(:clever_cluster, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: CleverClusterWeb.Telemetry
    end
  end
end
