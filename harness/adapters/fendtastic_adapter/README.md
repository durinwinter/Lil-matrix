# fendtastic Adapter

This adapter directory contains the configuration and bridge code for connecting **fendtastic** as a display layer subscriber on the durins-forge Zenoh PEA bus.

## Role

fendtastic is **not** the product under test. It is an **optional display adapter** that subscribes to `pea/{site}/#` and renders Factorio entities as MTP PEAs in its real-time industrial monitoring dashboard.

## What fendtastic Displays

Each Factorio entity on the Zenoh bus becomes a fendtastic dashboard element:

| MTP PEA Type | fendtastic Element |
|-------------|-------------------|
| `ChemicalReactorPEA` | Machine swimlane + fluid flow rates |
| `BufferPEA` | Tank level indicator (bar + %) |
| `PumpPEA` | Pump state indicator + flow tile |
| `PowerDistributionPEA` | Power network ribbon |
| `EnergyStoragePEA` | Accumulator charge bar |
| `ConveyorPEA` | Belt throughput sparkline |
| `FluidNetworkPEA` | Pipe segment + deadlock flag alarm |

## Files

| File | Purpose |
|------|---------|
| `eva-ics-config.yaml` | EVA-ICS v4 Zenoh pull source configuration |
| `unit-mapping.yaml` | PEA type → fendtastic dashboard component mapping |
| `start.sh` | Start fendtastic pointing at durins-forge Zenoh router |

## Quick Start

```bash
# Assumes Zenoh router already running (started by harness)
./harness/adapters/fendtastic_adapter/start.sh

# Dashboard available at http://localhost:3000
# PEAs appear as entities publish to the Zenoh bus
```

## Full wiring spec

See `specs/0300_feature_specs/0301_fendtastic_pea_adapter.md`
