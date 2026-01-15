defmodule CleverClusterWeb.PageController do
  @moduledoc false

  use CleverClusterWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
