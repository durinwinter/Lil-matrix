# Command Contract

## Overview

This document defines the command surface on the Zenoh PEA bus. Commands may be issued by:
- The **scenario runner** (disturbance injection)
- The **PUT** (the product under test, acting as orchestrator)
- **fendtastic** (if operator interactivity is enabled)
- Any system with write access to the Zenoh bus

The **factorio_bridge** consumes commands and translates them into Factorio world events.

---

## Zenoh Topic Schema

### Commands → Factorio

```
pea/{site}/{pea_id}/cmd/{tag}
```

**Payload (JSON)**:
```json
{
  "ts": 1708000000.123,
  "value": false,
  "requester": "scenario_runner",
  "timeout_ms": 5000
}
```

| Field | Type | Description |
|-------|------|-------------|
| `ts` | float | Unix epoch, command issue time |
| `value` | any | Target value |
| `requester` | string | Identity of issuing agent |
| `timeout_ms` | int | Max ms to wait for ack (0 = fire-and-forget) |

### Acknowledgements (Factorio bridge → requester)

```
pea/{site}/{pea_id}/ack/{tag}
```

**Payload (JSON)**:
```json
{
  "ts": 1708000000.456,
  "cmd_ts": 1708000000.123,
  "status": "OK",
  "reason": null
}
```

| `status` | Meaning |
|----------|---------|
| `OK` | Command accepted and applied to world |
| `REJECTED` | Command violated safety limits |
| `TIMEOUT` | World did not respond within `timeout_ms` |
| `ERROR` | Internal bridge error |

---

## Available Commands by PEA Type

### All PEA Types
| Tag | Type | Values | Description |
|-----|------|--------|-------------|
| `enable` | bool | true/false | Start/Stop the PEA (MTP `Start`/`Stop` service) |

### `PowerDistributionPEA`
| Tag | Type | Values | Description |
|-----|------|--------|-------------|
| `power.enable` | bool | true/false | Connect/disconnect electric network |
| `power.accumulator.discharge` | bool | true/false | Force accumulator discharge |

### `PumpPEA`
| Tag | Type | Values | Description |
|-----|------|--------|-------------|
| `enable` | bool | true/false | Enable/disable pump |

### `FluidNetworkPEA`
| Tag | Type | Values | Description |
|-----|------|--------|-------------|
| `valve.position` | float | 0.0–1.0 | Set valve position |

### `ChemicalReactorPEA`
| Tag | Type | Values | Description |
|-----|------|--------|-------------|
| `enable` | bool | true/false | Enable/disable machine |
| `rate` | float | 0.0–1.0 | Throughput rate (cracking intensity, etc.) |

### `TransportNodePEA` (train stop)
| Tag | Type | Values | Description |
|-----|------|--------|-------------|
| `train.limit` | int | 0–N | Set train stop limit |

---

## Safety Constraints

These are enforced by the factorio_bridge before applying any command to the world:

| Constraint | Rule |
|-----------|------|
| Rate limiting | Max 60 enable/disable commands per minute per PEA (guardrail G001) |
| Valve range | `valve.position` must be in [0.0, 1.0] |
| Pump interlock | Cannot enable a `PumpPEA` if upstream `BufferPEA.buffers.level.*` < 5% (guardrail G004) |
| FAULT interlock | In FAULT state, only `enable=false` commands accepted (guardrail G002) |

See `specs/0500_guardrails/safety_rules.md` for full definitions.

---

## Requester Identities

| Requester string | Source |
|-----------------|--------|
| `scenario_runner` | durins-forge CI scenario disturbance injection |
| `fendtastic` | Operator action via fendtastic dashboard |
| `eva-ics` | EVA-ICS v4 automation rule |
| `put/{name}` | Product under test, where `{name}` is the PUT identifier |

requester strings are logged and used in post-scenario forensic reports.
