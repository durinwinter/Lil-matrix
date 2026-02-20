# 0050 — MTP PEA Model

## What is an MTP PEA?

In **NAMUR/VDMA Module Type Package (MTP)** terminology:

- **PEA (Process Equipment Assembly)**: A self-contained, fully automated functional module that performs one or more specific process functions. It has its own automation intelligence, self-describes its services and interfaces, and can be integrated into any Process Orchestration Layer (POL) via a standardised MTP interface.
- **MTP**: The machine-readable file that describes a PEA's capabilities, interfaces, data objects, and services in a vendor-neutral way.

In **durins-forge**, Factorio entities are modelled as MTP PEAs. Each entity publishes telemetry and accepts commands over the Zenoh bus using a standardised namespace. Any subscriber — a monitoring dashboard, a controller, a scenario evaluator — can interact with PEAs without knowing the underlying implementation.

---

## PEA Zenoh Namespace

All PEA data uses this topic structure:

```
pea/{site}/{pea_id}/tel/{tag}    ← telemetry (read-only, published by harness)
pea/{site}/{pea_id}/cmd/{tag}    ← commands  (write, accepted by PUT or harness)
pea/{site}/{pea_id}/ack/{tag}    ← acknowledgements (published on command receipt)
pea/{site}/{pea_id}/meta         ← PEA self-description (published at startup)
```

**Example**: `pea/refinery_01/crude_separator/tel/buffers.level.crude`

### `meta` payload

```json
{
  "pea_id": "crude_separator",
  "pea_type": "ChemicalReactorPEA",
  "display_name": "Crude Oil Separator",
  "site": "refinery_01",
  "services": ["separate", "drain", "flush"],
  "tel_tags": ["buffers.level.crude", "machine.state", "fluid.flow_rate.in"],
  "cmd_tags": ["enable", "drain.enable"],
  "source": "factorio:entity:oil-refinery:42"
}
```

---

## Factorio Entity → MTP PEA Mapping

| Factorio Entity | MTP PEA Type | `pea_id` Pattern | Key Tel Tags |
|----------------|-------------|-----------------|-------------|
| Oil Refinery | `ChemicalReactorPEA` | `refinery_{n}` | `machine.state`, `fluid.flow_rate.*`, `buffers.level.*` |
| Chemical Plant | `ChemicalReactorPEA` | `chem_plant_{n}` | `machine.state`, `recipe.active` |
| Pumpjack | `PumpPEA` | `pumpjack_{n}` | `machine.state`, `fluid.yield_pct` |
| Storage Tank | `BufferPEA` | `tank_{fluid}_{n}` | `buffers.level.{fluid}`, `fluid.temperature` |
| Offshore Pump | `PumpPEA` | `offshore_pump_{n}` | `machine.state`, `fluid.flow_rate.out` |
| Fluid Pump (inline) | `PumpPEA` | `pump_{n}` | `machine.state`, `fluid.flow_rate.out` |
| Steam Engine | `PowerGeneratorPEA` | `steam_engine_{n}` | `power.output_kw`, `machine.state` |
| Solar Panel | `PowerGeneratorPEA` | `solar_{n}` | `power.output_kw` |
| Accumulator | `EnergStoragePEA` | `accumulator_{n}` | `power.battery_level`, `power.charge_rate` |
| Electric Pole (network) | `PowerDistributionPEA` | `powernet_{n}` | `power.net_available`, `power.consumption_total` |
| Transport Belt (segment) | `ConveyorPEA` | `belt_{segment_id}` | `belt.items_per_minute`, `belt.utilisation` |
| Inserter | `TransferPEA` | `inserter_{n}` | `machine.state`, `transfer.items_per_minute` |
| Train Stop | `TransportNodePEA` | `stop_{name}` | `train.limit`, `train.waiting_count` |
| Pipe (junction) | `FluidNetworkPEA` | `pipe_{segment_id}` | `fluid.flow_rate`, `fluid.pressure`, `deadlock.flag` |

---

## PEA States (standard)

All PEAs must publish `machine.state` with one of:

| State | Meaning |
|-------|---------|
| `RUNNING` | Operating normally at intended throughput |
| `IDLE` | Enabled but waiting for input (starved) |
| `FAULT` | Error condition — intervention required |
| `DISABLED` | Commanded off or powered down |
| `STARTING` | Transitioning from DISABLED → RUNNING |
| `STOPPING` | Transitioning from RUNNING → DISABLED |

---

## PEA Services (standard commands)

MTP defines services as named operations. In durins-forge, these map to Zenoh command tags:

| Service Name | Command Tag | Value Type | Description |
|-------------|------------|-----------|-------------|
| `Start` | `enable` | bool: `true` | Begin operation |
| `Stop` | `enable` | bool: `false` | Cease operation |
| `Drain` | `drain.enable` | bool | Drain fluid contents |
| `SetRate` | `rate` | float 0.0–1.0 | Set throughput rate |
| `SetValve` | `valve.position` | float 0.0–1.0 | Set valve position |
| `SetLimit` | `train.limit` | int | Set train stop limit |

---

## How fendtastic Uses PEAs

fendtastic subscribes to `pea/{site}/#` via its EVA-ICS v4 connector. Each PEA maps to a set of EVA-ICS **units**:

1. The `meta` topic registers the PEA in fendtastic's unit registry
2. `tel/*` tags become EVA-ICS items → streamed to fendtastic dashboard via Zenoh
3. fendtastic renders each PEA as:
   - A machine state swimlane row
   - Spot value tiles (level, flow rate, power)
   - A 3D isometric machine object (keyed by `pea_type`)
   - An alarm lane for `machine.state == FAULT` transitions

See `specs/0300_feature_specs/0301_fendtastic_pea_adapter.md` for the full wiring spec.

---

## How Scenarios Use PEAs

Scenarios evaluate whether the **product under test** (PUT) responds correctly to PEA events. The scenario runner:

1. Subscribes to all `pea/{site}/#` topics
2. Injects disturbances via `pea/{site}/{pea_id}/cmd/{tag}` (acting as orchestrator)
3. Collects telemetry into a time-series log
4. Evaluates pass/fail against PEA state transitions and metric thresholds

The PUT is whatever system is connected to the Zenoh bus — it could be fendtastic, a custom PLC bridge, an automation agent, or a bare EVA-ICS installation.
