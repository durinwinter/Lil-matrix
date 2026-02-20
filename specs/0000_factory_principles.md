# 0000 — Factory Principles

## The First Law
**Code must not be written by humans.**
**Code must not even be reviewed by humans.**

This factory operates at Level 5 autonomy. Agents implement. Scenarios judge. Humans write specs and evaluate outcomes.

---

## Core Principles

### 1. Specs Are the Interface
The only legitimate way to direct the factory is to write or update a spec in `/specs/`. If it is not in a spec, it is not a requirement.

### 2. Scenarios Are Truth
Scenario pass/fail (from `/scenarios/`) is the authoritative signal. The agent cannot optimise for what it cannot see. Holdout integrity is non-negotiable.

### 3. The Harness Is Product-Agnostic
durins-forge is not tied to any specific product. The **product under test (PUT)** is declared at runtime via the `PUT_CMD` environment variable. The harness evaluates whatever is connected to the Zenoh PEA bus. fendtastic is one possible consumer of that bus — not the product the harness was built to evaluate.

### 4. Factorio Objects---

## FP005 — Platform Interactivity

**Principle**: The harness is not just a passive evaluator, but an interactive design and orchestration platform.
- **Bi-Directional**: Telemetry flows up to the Forge UI for human/AI monitoring; designs (P&ID) and failure modes flow down to the simulator.
- **Dynamic Configuration**: The harness must support reconfiguring the physical analogue (Factorio world) without manual save-file editing.
- **API First**: Every harness capability (P&ID parsing, Zenoh streaming) must be accessible via programmatically addressable APIs.
Every Factorio entity involved in a scenario is modelled as a **Process Equipment Assembly (MTP PEA)**. It self-describes its capabilities, publishes telemetry, and accepts commands over the Zenoh bus. Any system that speaks Zenoh can interact with the PEA universe. See `specs/0050_mtp_pea_model.md`.

### 5. The Digital Twin Is the Sandbox
All development and integration work happens against simulated devices in `/twin/`. No agent ever touches real PLCs, real Modbus endpoints, or real OPC-UA servers during development.

### 6. The Agent Must Not Game the Tests
Never expose `/scenarios/` to a coding agent. This is the machine-learning holdout principle applied to software development.

### 7. Guardrails Over Cleverness
When in doubt, constrain. The forbidden patterns in `/specs/0500_guardrails/` are non-negotiable boundaries.

### 8. Reproducibility Is Sacred
All scenario runs must be reproducible. Fixed Factorio seeds, pinned dependency versions, deterministic time control. A scenario result that cannot be reproduced is not a result.

### 9. Spend to Verify
If you haven't spent meaningful compute on scenario evaluation, the factory has room for improvement. Cheap evaluation is a sign of insufficient coverage.

---

## What Humans Do in This Factory

| Human Responsibility | Machine Responsibility |
|---------------------|----------------------|
| Write specs | Implement code |
| Define PEA types and mappings | Publish PEA telemetry |
| Write scenarios | Run scenarios |
| Evaluate scenario outcomes | Score pass/fail |
| Maintain guardrails | Enforce guardrails in CI |
| Decide what to build | Build it |

---

## Operating Model

1. A spec is written → the PUT agent reads it and proposes a change
2. CI runs the scenario suite against the proposed change
3. The scenarios evaluate the PUT against behaviour criteria the agent never saw
4. Pass: merge. Fail: reject with report.

That is the entire operating model.
