# 0200 — Architecture

## System Diagram

```
┌─────────────────────────────────────────────────────────────────────────┐
│                           durins-forge                                   │
│                                                                          │
│  ┌──────────────┐    ┌──────────────────────────────────────────────┐  │
│  │  /specs/     │───▶│   PUT agent (reads specs, writes PUT code)   │  │
│  │  (visible)   │    └──────────────────────────────────────────────┘  │
│  └──────────────┘                                                        │
│                                                                          │
│  ┌──────────────┐    ┌──────────────────────────────────────────────┐  │
│  │ /scenarios/  │───▶│       CI harness (runs, scores, reports)     │  │
│  │  (holdout)   │    └──────────────────────────────────────────────┘  │
│  └──────────────┘                          │                            │
│                                            ▼                            │
│              ┌─────────────────────────────────────────────────────┐   │
│              │             Zenoh PEA bus                            │   │
│              │    pea/{site}/{pea_id}/tel/{tag}                     │   │
│              │    pea/{site}/{pea_id}/cmd/{tag}                     │   │
│              │    pea/{site}/{pea_id}/meta                          │   │
│              └──────────────────┬──────────────────────────────────┘   │
│                                 │                                        │
│         ┌───────────────────────┼────────────────────────────┐          │
│         ▼                       ▼                            ▼          │
│  ┌─────────────┐      ┌─────────────────┐         ┌────────────────┐  │
│  │  Factorio   │      │ Product Under   │         │  fendtastic    │  │
│  │  (headless) │      │ Test (PUT)      │         │  (optional)    │  │
│  │  via bridge │      │ $PUT_CMD        │         │  display layer │  │
│  └─────────────┘      └─────────────────┘         └────────────────┘  │
│         │                                                               │
│  ┌─────────────┐      ┌─────────────────┐                              │
│  │ /twin/      │      │  /eval/         │                              │
│  │ Modbus stub │      │  score.py       │                              │
│  │ OPC-UA stub │      │  reports/       │                              │
│  └─────────────┘      └─────────────────┘                              │
└─────────────────────────────────────────────────────────────────────────┘
```

Key facts:
- **Factorio bridge** produces PEA telemetry to Zenoh — it does not test anything
- **PUT** ($PUT_CMD) subscribes/publishes to Zenoh — it is what gets evaluated
- **fendtastic** subscribes to Zenoh PEAs and displays them — it is one optional consumer
- **Scenario runner** evaluates pass/fail against holdout criteria — it also subscribes to Zenoh and injects disturbances via commands

---

## Data Flows

### PEA Telemetry (Factorio → Zenoh bus)
```
Factorio world (headless)
  └─▶ factorio_bridge Lua mod
       └─▶ RCON client reads entity state
            └─▶ map Factorio entity → PEA type + tags
                 └─▶ publish: pea/{site}/{pea_id}/tel/{tag}  (GOOD quality)
                 └─▶ publish: pea/{site}/{pea_id}/meta       (at startup)
```

### PEA Commands (PUT/Orchestrator → Zenoh → Factorio)
```
PUT (or scenario runner) publishes: pea/{site}/{pea_id}/cmd/enable = false
  └─▶ factorio_bridge consumes
       └─▶ maps to Factorio RCON command: entity.active = false
            └─▶ Factorio executes in world
                 └─▶ telemetry updates reflect new state
```

### fendtastic Display Path (Zenoh → fendtastic)
```
fendtastic eva-ics-connector subscribes to: pea/{site}/#
  └─▶ maps each pea_id to an EVA-ICS unit
       └─▶ tel/* tags → EVA-ICS items → streamed to React dashboard via Zenoh
            └─▶ fendtastic renders: swimlane, spot values, 3D isometric, alarms
```

### Field Device Path (Modbus/OPC-UA twin → PUT)
```
/twin/services/modbus_stub/ (Python, port 5020)
  └─▶ PUT polls Modbus registers
       └─▶ PUT translates register values → PEA telemetry
            └─▶ PUT publishes to pea/{site}/{pea_id}/tel/{tag}
```
*(Used when the PUT is a protocol bridge, not a direct Zenoh subscriber)*

### Scenario Evaluation Path
```
Scenario spec defines: disturbances + pass criteria
  └─▶ scenario_controller.py:
       ├─▶ subscribes to pea/{site}/#  (collects telemetry log)
       ├─▶ at T+N, publishes disturbance: pea/{site}/{pea_id}/cmd/enable = false
       └─▶ evaluates pass/fail at end of run
            └─▶ eval/score.py emits report
```

---

## Component Responsibilities

| Component | Responsibility |
|-----------|---------------|
| `harness/adapters/factorio_bridge/` | Translate Factorio entity state ↔ MTP PEA on Zenoh |
| `twin/services/modbus_stub/` | Simulated Modbus TCP device for PUT field connectivity |
| `twin/services/opcua_stub/` | Simulated OPC-UA device for PUT field connectivity |
| `harness/adapters/fendtastic_adapter/` | Wire fendtastic EVA-ICS connector to PEA Zenoh bus |
| `harness/runner/` | Orchestrate scenario: start services, run controller, collect, score |
| `eval/score.py` | Apply rubric to telemetry log, emit PASS/FAIL |
| `$PUT_CMD` | The product under test — anything that speaks Zenoh PEA protocol |

## Protocol Stack

| Layer | Technology |
|-------|-----------|
| Messaging | Zenoh 0.11.x |
| PEA namespace | `pea/{site}/{pea_id}/tel\|cmd\|ack\|meta` |
| Field devices (simulated) | Modbus TCP (pymodbus), OPC-UA (opcua-asyncio) |
| Factorio control | RCON over TCP |
| Factorio display (optional) | fendtastic → EVA-ICS v4 → Zenoh subscriber |
