# Telemetry Contract

## Overview

This document defines the telemetry that the **durins-forge harness** publishes on the Zenoh PEA bus, and that all subscribers (PUT, fendtastic, scenario runner) consume.

The harness is the *publisher* of PEA telemetry. Consumers do not care which underlying system (Factorio, Modbus stub, real device) produced the data — they subscribe to the standardised PEA namespace.

---

## Zenoh Topic Schema

All telemetry uses the **MTP PEA namespace**:

```
pea/{site}/{pea_id}/tel/{tag}
pea/{site}/{pea_id}/meta
```

| Field | Type | Description |
|-------|------|-------------|
| `site` | string | Site identifier (e.g. `refinery_01`) |
| `pea_id` | string | PEA instance ID (e.g. `crude_separator`, `tank_heavy_01`) — see `0050_mtp_pea_model.md` |
| `tag` | string | Tag name from the tables below |

**Telemetry payload (JSON)**:
```json
{
  "ts": 1708000000.123,
  "value": 42.7,
  "unit": "L/min",
  "quality": "GOOD",
  "source": "factorio:entity:oil-refinery:42"
}
```

| Field | Type | Values |
|-------|------|--------|
| `ts` | float | Unix epoch seconds, millisecond precision |
| `value` | number \| bool \| string | Engineering unit value |
| `unit` | string | SI unit or empty string |
| `quality` | string | `GOOD`, `BAD`, `UNCERTAIN`, `STALE` |
| `source` | string | `factorio:entity:{type}:{id}` or `modbus:{unit}:{addr}` or `opcua:{node_id}` |

**PEA meta payload (JSON)**:
```json
{
  "pea_id":      "crude_separator",
  "pea_type":    "ChemicalReactorPEA",
  "display_name":"Crude Oil Separator",
  "site":        "refinery_01",
  "services":    ["Start", "Stop"],
  "tel_tags":    ["machine.state", "buffers.level.crude", "fluid.flow_rate.in"],
  "cmd_tags":    ["enable"],
  "source":      "factorio:entity:oil-refinery:42"
}
```

---

## Required Tags per PEA Type

### All PEA Types (universal)

| Tag | Unit | Update Rate |
|-----|------|-------------|
| `machine.state` | string enum | on-change |
| `alarms.active_count` | int | on-change |

### `PowerDistributionPEA` (electric network)

| Tag | Unit | Update Rate |
|-----|------|-------------|
| `power.net_available` | W | 1 Hz |
| `power.consumption_total` | W | 1 Hz |
| `power.generation_total` | W | 1 Hz |

### `EnergyStoragePEA` (accumulator)

| Tag | Unit | Update Rate |
|-----|------|-------------|
| `power.battery_level` | % | 1 Hz |
| `power.charge_rate` | W | 1 Hz |

### `PowerGeneratorPEA` (steam engine, solar)

| Tag | Unit | Update Rate |
|-----|------|-------------|
| `power.output_kw` | kW | 1 Hz |
| `machine.state` | string | on-change |

### `BufferPEA` (storage tank)

| Tag | Unit | Update Rate |
|-----|------|-------------|
| `buffers.level.{fluid}` | % | 1 Hz |
| `fluid.temperature` | °C | 1 Hz |

### `FluidNetworkPEA` (pipe junction)

| Tag | Unit | Update Rate |
|-----|------|-------------|
| `fluid.flow_rate` | L/min | 2 Hz |
| `deadlock.flag` | bool | 1 Hz |
| `deadlock.duration_s` | s | 1 Hz |

### `ConveyorPEA` (belt segment)

| Tag | Unit | Update Rate |
|-----|------|-------------|
| `belt.items_per_minute` | items/min | 2 Hz |
| `belt.utilisation` | % | 1 Hz |

### `PumpPEA` (pump, pumpjack, offshore pump)

| Tag | Unit | Update Rate |
|-----|------|-------------|
| `fluid.flow_rate.out` | L/min | 2 Hz |
| `machine.state` | string | on-change |

### `ChemicalReactorPEA` (oil refinery, chemical plant)

| Tag | Unit | Update Rate |
|-----|------|-------------|
| `fluid.flow_rate.in` | L/min | 2 Hz |
| `fluid.flow_rate.out.{product}` | L/min | 2 Hz |
| `machine.state` | string | on-change |
| `recipe.active` | string | on-change |

---

## Quality Semantics

| Quality | Meaning |
|---------|---------|
| `GOOD` | Current, source responsive |
| `UNCERTAIN` | Plausible but source not recently confirmed |
| `BAD` | Source unreachable or returned error |
| `STALE` | Exceeded staleness threshold (> 5 s default) |

---

## Consumer Expectations

### Scenario Runner
Collects all `pea/{site}/#/tel/#` into a time-series log and evaluates pass/fail criteria.
Expects all required tags to appear within 10 seconds of harness startup.

### fendtastic
Subscribes to `pea/{site}/#` via EVA-ICS v4 connector.
Uses `meta` to register PEAs in its unit registry and figure out which dashboard component to render.

### PUT (product under test)
The PUT may subscribe to `pea/{site}/#` to read process state, or it may poll the Modbus/OPC-UA stubs in `/twin/` directly. Both paths are valid. If it reads twin stubs, it is expected to *republish* normalised telemetry onto the PEA bus.
