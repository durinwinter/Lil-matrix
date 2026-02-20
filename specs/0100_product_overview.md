# 0100 — Product Overview (Harness)

## What is durins-forge?

**durins-forge** is a general-purpose dark-factory scenario harness for industrial control and automation systems. It is not a product in itself — it is the *evaluation environment*.

It does three things:
1. **Simulates a physical process** using Factorio (oil refining, fluid networks, power grids), exporting each entity as an MTP PEA on the Zenoh bus
2. **Provides simulated field devices** (Modbus TCP, OPC-UA) via `/twin/` so any PUT can develop against realistic device stubs
3. **Evaluates** any product under test against holdout behavioral scenarios

---

## What is the "Product Under Test"?

The PUT is whatever system connects to the durins-forge Zenoh PEA bus. It is declared at runtime:

```bash
PUT_CMD="./my-controller --config ci.yaml" \
  ./harness/runner/run_scenarios.sh
```

The PUT could be:
- An **automation controller** that reads PEA telemetry and issues commands
- An **EVA-ICS v4 installation** managing a set of PEAs
- **fendtastic** in display-adapter mode (subscribes to `pea/#`, renders dashboard)
- A **custom protocol bridge** connecting Zenoh PEAs to a DCS
- An **AI agent** that manages the factory autonomously
- Anything that speaks Zenoh

---

## What is fendtastic?

[fendtastic](https://github.com/durinwinter/fendtastic) is a real-time industrial monitoring dashboard built on Rust (Actix-web), Zenoh, EVA-ICS v4, and React. It subscribes to `pea/{site}/#` and renders:
- Machine state swimlanes
- Alarm management lanes
- Spot value tiles
- Time-synchronized graphs
- 3D isometric machine views (keyed by PEA type)

In the context of durins-forge, fendtastic is an **optional display adapter**. You can run Factorio scenarios with fendtastic connected to get a live visual of the PEA universe. But the scenarios evaluate system behaviour — not fendtastic specifically.

**fendtastic makes individual Factorio objects legible as MTP PEAs in its dashboard.** An oil refinery becomes a `ChemicalReactorPEA` swimlane. A storage tank becomes a `BufferPEA` with a live level indicator. This is the primary value of the fendtastic integration: turning the game world into an inspectable industrial process.

See `specs/0300_feature_specs/0301_fendtastic_pea_adapter.md` for wiring detail.

---

## What durins-forge is NOT

- It is **not** a SCADA system
- It is **not** a historian
- It is **not** a controller
- It is **not** coupled to fendtastic — fendtastic is one consumer among many
- It is **not** a tool for evaluating UI dashboards

---

## The MTP PEA Model

Every Factorio entity that participates in a scenario is an **MTP Process Equipment Assembly (PEA)**:

- Self-contained functional module
- Publishes telemetry on `pea/{site}/{pea_id}/tel/{tag}`
- Accepts commands on `pea/{site}/{pea_id}/cmd/{tag}`
- Self-describes its capabilities on `pea/{site}/{pea_id}/meta`
- Has a standard set of states: `RUNNING`, `IDLE`, `FAULT`, `DISABLED`

See `specs/0050_mtp_pea_model.md` for the full entity → PEA mapping.

---

## Target Environment

- **Factorio**: v2.x headless server (Linux), fixed seed, deterministic time scale
- **Modbus TCP stub**: `twin/services/modbus_stub/` (pymodbus)
- **OPC-UA stub**: `twin/services/opcua_stub/` (opcua-asyncio)
- **Zenoh**: 0.11.x router (Docker)
- **PUT**: anything that speaks Zenoh — no language or platform restriction
- **fendtastic** (optional): Rust + Node.js, launched via `dev.sh`

---

## Success Criteria for the Harness

The harness is doing its job when:
- A Factorio oil refinery world runs to completion with all P1 scenarios passing
- PEA telemetry is publishing with `GOOD` quality for all entities within 10s of startup
- Scenario results are reproducible across identical conditions
- The PUT under evaluation cannot see the contents of `/scenarios/`
