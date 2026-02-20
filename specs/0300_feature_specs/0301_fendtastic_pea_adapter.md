# 0301 — fendtastic PEA Adapter

## Purpose

This spec describes how to wire [fendtastic](https://github.com/durinwinter/fendtastic) as a **display adapter** for the durins-forge Zenoh PEA bus. When connected, fendtastic renders every Factorio object as an MTP PEA in its real-time industrial monitoring dashboard.

fendtastic is **optional**. durins-forge scenarios run with or without it. Its value is making the Factorio process legible to a human operator in the same way a real SCADA system would.

---

## How It Works

fendtastic connects via its **EVA-ICS v4 `eva-ics-connector`** backend service. EVA-ICS v4 provides a native Zenoh subscriber that maps Zenoh topics to EVA-ICS units. fendtastic's React frontend then renders those units.

```
Zenoh PEA bus: pea/{site}/{pea_id}/tel/{tag}
  └─▶ EVA-ICS v4 (zenoh pull source)
       └─▶ EVA-ICS unit: {site}.{pea_id}.{tag}
            └─▶ fendtastic React dashboard:
                 ├─▶ Machine state swimlane (pea_type → swimlane row)
                 ├─▶ Spot value tile (tag → value + unit)
                 ├─▶ Alarm lane (machine.state == FAULT)
                 └─▶ 3D isometric view (keyed by pea_type)
```

---

## EVA-ICS v4 Configuration

In `fendtastic/config/eva-ics-connector.yaml`, add a Zenoh pull source for the durins-forge bus:

```yaml
zenoh:
  sources:
    - id: durins_forge
      locators:
        - tcp/127.0.0.1:7447        # or wherever Zenoh router runs
      subscribe:
        - key: "pea/{site}/#"       # subscribe to all PEAs at runtime site
      item_mapping:
        pattern: "pea/(?P<site>[^/]+)/(?P<pea_id>[^/]+)/tel/(?P<tag>.+)"
        eva_id: "{site}.{pea_id}.{tag}"
        value_path: "$.value"
        quality_path: "$.quality"
        ts_path: "$.ts"
```

---

## PEA Type → Dashboard Component Mapping

| `pea_type` | fendtastic Component |
|-----------|---------------------|
| `ChemicalReactorPEA` | Chemical reactor swimlane + fluid flow spot values |
| `BufferPEA` | Tank level bar + fill percentage |
| `PumpPEA` | Pump status indicator + flow rate tile |
| `PowerDistributionPEA` | Power network ribbon (net available vs. consumption) |
| `EnergyStoragePEA` | Accumulator charge level bar |
| `PowerGeneratorPEA` | Generator output tile |
| `ConveyorPEA` | Belt throughput graph |
| `FluidNetworkPEA` | Pipe segment with flow rate + deadlock flag |
| `TransportNodePEA` | Train stop indicator + queue count |

The `meta` topic (`pea/{site}/{pea_id}/meta`) provides `pea_type` to fendtastic so it can select the correct component automatically.

---

## Alarm Mapping

The fendtastic alarm lane subscribes to `machine.state` for each PEA:

| State transition | Alarm action |
|-----------------|-------------|
| Any → `FAULT` | Raise alarm: `{display_name} — FAULT` |
| Any → `IDLE` (> 60 s) | Raise warning: `{display_name} — STARVED` |
| `FAULT` → `RUNNING` | Auto-clear alarm |

---

## Starting fendtastic Against durins-forge

```bash
# Terminal 1: start Zenoh router (shared with durins-forge harness)
docker run --rm -p 7447:7447 -p 8000:8000 \
  -v ./config/zenoh-router.json5:/etc/zenoh/config.json5:ro \
  eclipse/zenoh:latest -c /etc/zenoh/config.json5

# Terminal 2: start durins-forge harness (starts Factorio + bridge → PEAs on Zenoh)
PUT_CMD="none" ./harness/runner/run_one.sh S001

# Terminal 3: start fendtastic (connects to same Zenoh router, subscribes to pea/#)
cd /path/to/fendtastic && ./dev.sh
```

Access fendtastic dashboard at http://localhost:3000 — PEAs appear as the scenario runs.

---

## fendtastic as the PUT

You can also evaluate fendtastic's *backend* (EVA-ICS connector + Rust API) as the PUT under test — testing whether it correctly subscribes, maps quality flags, handles reconnects, etc.:

```bash
# fendtastic IS the PUT
PUT_CMD="cd /path/to/fendtastic && cargo run --bin eva-ics-connector" \
  ./harness/runner/run_scenarios.sh --filter-priority P1
```

In this mode, scenarios evaluate whether fendtastic's backend correctly reflects PEA quality changes (GOOD → STALE → BAD) and alarm transitions.
