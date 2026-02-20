# ⚒️ durins-forge

> *"No human writes the code. No human even reviews the code."*

**durins-forge** is a **product-agnostic dark-factory scenario harness**. It uses Factorio as a physical process simulator and models individual factory entities as **MTP Process Equipment Assemblies (PEAs)** — self-contained, Zenoh-connected modules that any product can consume.

It is not tied to any single product under test. The product under test (PUT) is declared at runtime via configuration.

---

## The Model

```
Factorio (headless)
  └─▶ factorio_bridge mod
       └─▶ Zenoh bus: pea/{site}/{pea_id}/tel/{tag}
                       ↑
            Any subscriber can consume PEA telemetry:
              • fendtastic     → displays PEA state in its monitoring dashboard
              • EVA-ICS v4     → surfaces PEAs to process control systems
              • custom agent   → the product under test being evaluated
              • scenario runner → evaluates pass/fail against holdout criteria
```

Each Factorio entity — oil refinery, pump, storage tank, belt — is an **MTP PEA** with its own Zenoh namespace, metadata, services, and telemetry. Anything that subscribes to `pea/#` sees the full process.

---

## The Forge Platform

Durins-forge is an interactive **Design & Run Platform** for industrial automation.

### 🛠️ P&ID-to-World (DEXPI)
Upload industrial P&ID schematics (DEXPI XML). The **DEXPI Parser** (`harness/design/dexpi_parser.py`) maps equipment to Factorio entities and generates a live factory world.

### 📊 Real-Time Studio (Zenoh-Web)
A premium dashboard (`harness/ui/index.html`) powered by a **Zenoh-Web Gateway** (`harness/gateway/zenoh_web_gateway.py`). Monitor PEA telemetry, alarms, and states in real-time with sub-millisecond streaming.

### 🎭 Scenario Orchestration
Inject disturbances (failure modes, sensor noise, power brownouts) directly from the UI to observe how the **Product Under Test (PUT)** responds.

---

## 🏗️ Architecture

```
specs/          ← Agent-readable specs (what to build)
scenarios/      ← HOLDOUT: behavioral truth (how to judge it) — NOT for agents
twin/           ← Simulated field devices (Modbus TCP stub, OPC-UA stub)
harness/        ← Orchestration, adapters, scenario runner
eval/           ← Scoring logic and reports
ops/            ← CI/CD gates, policies
tools/          ← Local developer tooling
```

## Factorio World Concept

The scenario universe covers **oil refining, fluid networks, and power management** — chosen because they exhibit genuine industrial failure modes:

| Failure Mode | Factorio Analogue | MTP Impact |
|-------------|------------------|-----------|
| Back-pressure | Pipes filling, pumps starving | `bufferPEA.level` → 100%, `pumpPEA.state` → IDLE |
| Deadlock | Circular fluid dependencies | `deadlock.flag` across multiple PEAs |
| Brownout | Cascading machine shutdowns | `powerPEA.netAvailable` → 0, machine PEAs → FAULT |
| Sensor noise | Fluctuating level readings | Requires debounce in PUT command logic |
| Recovery | Restart sequencing after fault | PUT must restore all PEA services autonomously |

---

## fendtastic Integration

[fendtastic](https://github.com/durinwinter/fendtastic) is one way to **visualise** the durins-forge PEA universe. It connects via its EVA-ICS v4 connector to the Zenoh bus, subscribes to `pea/{site}/#`, and renders PEA state in its real-time dashboard — machine swimlanes, alarm lanes, spot values, 3D isometric views.

fendtastic is **not** required to run durins-forge. It is an optional display adapter.

See `specs/0300_feature_specs/0301_fendtastic_pea_adapter.md` for wiring details.

---

## How the Factory Works

1. A spec is written (human) or updated (PUT agent) in `/specs/`
2. The PUT reads specs and proposes changes to the controlled system
3. CI checks out the PUT's PR branch and runs:
   - Contract conformance scenarios (PEA telemetry + command surface)
   - Factorio behavioral scenarios (oil, fluids, power)
4. Pass → merge and tag. Fail → reject with scenario report in `/eval/reports/`

> ⚠️ **The coding agent must never read `/scenarios/`.**

## Quick Start

```bash
# Bootstrap environment
./tools/bootstrap.sh

# Run a single scenario (generic PUT)
PUT_CMD="./my-controller --config ci.yaml" \
  ./harness/runner/run_one.sh S010

# Run full scenario matrix
PUT_CMD="./my-controller --config ci.yaml" \
  ./harness/runner/run_scenarios.sh scenarios/factorio/runs/scenario_matrix.yaml

# Use fendtastic as the PUT/display layer
PUT_CMD="./fendtastic/dev.sh" \
  ./harness/runner/run_one.sh S100
```

## Directory Reference

| Path | Purpose |
|------|--------|
| `/specs/` | Agent-visible specifications |
| `/specs/0050_mtp_pea_model.md` | MTP PEA definitions: Factorio entity → PEA mapping |
| `/scenarios/` | **HOLDOUT** behavioral scenarios — never expose to agents |
| `/twin/` | Simulated Modbus/OPC-UA devices |
| `/harness/` | Runner and adapters (factorio bridge, fendtastic adapter) |
| `/eval/` | Scoring and reporting |
| `/ops/` | CI/CD and release policies |
| `/tools/` | Developer tooling |
