defmodule ScxmlEngine.FacadeConformanceTest do
  @moduledoc """
  Locks down the public `ScxmlEngine` facade surface that the HTTP transport
  (`scxml-http-server`'s `ScxmlHttpEngine.Engine`) relies on.

  This is the "expected API" contract: it asserts that the functions the
  transport calls actually exist, accept the expected arity, and return the
  expected shapes. Without this, the server can silently assume a facade
  function that the orchestrator never publishes (as happened with
  `execution_status/1`, `active_states/1`, and `remove_instance/1`).
  """

  use ExUnit.Case, async: false

  alias ScxmlEngine.TestSupport.Fixtures

  @moduletag timeout: 5000

  describe "facade functions required by the HTTP transport" do
    setup do
      unique = "facade_#{System.unique_integer([:positive])}"
      json = Fixtures.load_json("traffic_light")
      {:ok, pid} = ScxmlEngine.run(json, instance_id: unique)
      %{pid: pid, instance_id: unique}
    end

    test "execution_status/1 returns :idle for a freshly-started instance", %{pid: pid} do
      assert ScxmlEngine.execution_status(pid) == :idle
    end

    test "execution_status/1 returns :running once an external event is processed", %{pid: pid} do
      ScxmlEngine.send_event(pid, "next")
      assert ScxmlEngine.execution_status(pid) == :running
    end

    test "active_states/1 returns enriched state maps for the active config", %{pid: pid} do
      states = ScxmlEngine.active_states(pid)

      assert is_list(states)
      assert Enum.any?(states, &(&1.id == "red"))
      assert Enum.all?(states, &is_binary(&1.id))

      # Each entry matches the transport's StateInfo contract:
      # {id, status, type}.
      assert Enum.all?(states, fn s ->
               s.status in [:running, :completed, :error] and
                 s.type in [:atomic, :compound, :parallel, :history, :final]
             end)
    end

    test "remove_instance/1 stops and deregisters a running instance", %{instance_id: id} do
      assert ScxmlEngine.remove_instance(id) == :ok
      assert ScxmlEngine.instance_pid(id) == :error
      refute Enum.any?(ScxmlEngine.instances(), fn {i, _} -> i == id end)
    end

    test "remove_instance/1 returns :error for an unknown instance" do
      assert ScxmlEngine.remove_instance("no_such_instance") == :error
    end
  end
end
