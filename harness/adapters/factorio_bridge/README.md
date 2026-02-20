# Factorio Bridge Adapter

The `factorio_bridge` adapter connects durins-forge scenario runner to a headless Factorio instance. It is the "physical analogue" layer — translating Factorio world state into fendtastic-compatible telemetry, and translating scenario disturbance commands into Factorio world events.

## Architecture

```
Factorio (headless) ←—RCON—→ factorio_bridge ←—Zenoh—→ fendtastic
                                      ↑
                                scenario_controller.py
```

## Components

| File | Role |
|------|------|
| `launch_headless.sh` | Launches Factorio in headless mode with specified world save |
| `rcon_client.py` | RCON protocol client for issuing Lua commands to Factorio |
| `telemetry_reader.py` | Polls Factorio world state via RCON and publishes to Zenoh |
| `disturbance_injector.py` | Receives scenario disturbance events and replays as Factorio commands |
| `scenario_controller.py` | Orchestrates the scenario: timing, disturbances, telemetry collection, pass/fail |
| `mod/` | Factorio mod that exposes telemetry and command endpoints via `remote.call` |

## Factorio Mod

The bridge mod (`mod/`) must be installed to the Factorio mods directory before running scenarios. It provides:

- `remote.call("bridge", "get_telemetry")` → returns JSON of current world state
- `remote.call("bridge", "set_enable", entity_name, bool)` → enable/disable a machine
- `remote.call("bridge", "set_valve", entity_name, float)` → set fluid valve position
- `remote.call("bridge", "cut_power")` → disconnect all electric poles from generators
- `remote.call("bridge", "restore_power")` → reconnect power

## Telemetry Mapping

| Factorio Entity / Stat | Zenoh Tag |
|-----------------------|-----------|
| Inserter + belt throughput counter | `belt.items_per_minute` |
| Electric network stats | `power.net_available`, `power.consumption_total` |
| Accumulator charge | `power.battery_level` |
| Storage tank fluid level | `buffers.level.{fluid_name}` |
| Pipe fluid flow (via proxy entity) | `fluid.flow_rate.{pipe_name}` |
| Machine operational status | `machine.state.{entity_name}` |
| Custom deadlock detection circuit | `deadlock.flag`, `deadlock.duration_s` |

## Setup

```bash
# Install Factorio mod
cp -r harness/adapters/factorio_bridge/mod ~/.factorio/mods/bridge_0.0.1/

# Test RCON connection
python3 harness/adapters/factorio_bridge/rcon_client.py --test

# Run a world
./harness/adapters/factorio_bridge/launch_headless.sh \
    scenarios/factorio/worlds/oil_refinery_nominal.zip 15
```

## RCON Configuration

Set environment variables:
```
FACTORIO_RCON_HOST=127.0.0.1
FACTORIO_RCON_PORT=27015
FACTORIO_RCON_PASSWORD=durins_forge_ci
```
