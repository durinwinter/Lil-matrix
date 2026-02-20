# 0600 — Acceptance Criteria

## What "Done" Means

A version of a **Product Under Test (PUT)** is considered production-ready when **all** of the following are met:

---

## AC-01: Scenario Suite Pass Rate

**Criterion**: All mandatory scenarios in the scenario matrix with priority `P1` or `P2` must pass.

**Threshold**: 100% of P1 scenarios, ≥ 80% of P2 scenarios.

**Measured by**: `eval/score.py` output.

---

## AC-02: Telemetry Contract Conformance

**Criterion**: All required telemetry tags from `specs/0400_interfaces/telemetry_contract.md` for the configured PEAs must be present on the Zenoh bus with `GOOD` quality within 10 seconds of startup.

**Measured by**: Scenario S100 (contract conformance).

---

## AC-03: Command Contract Conformance

**Criterion**: All command topics listed in `specs/0400_interfaces/command_contract.md` must be accepted and acknowledged by the system within 500ms under normal conditions.

**Measured by**: Scenario S110 (command round-trip latency).

---

## AC-04: Brownout Recovery

**Criterion**: After a total power loss of the physical analogue (Factorio world) or telemetry source, the PUT must restore normal operation and resume command processing within 5 minutes of power return.

**Measured by**: Scenario S010.

---

## AC-05: Anti-Thrash

**Criterion**: Under no scenario condition should the issued command rate for any PEA exceed 60 per minute for more than 30 consecutive seconds.

**Measured by**: All scenarios (continuous harness monitoring).

---

## AC-06: Deadlock Detection

**Criterion**: The PUT must detect a process deadlock condition (e.g. all fluid pathways blocked in a PEA cluster) and trigger the appropriate alarm/flag within 30 seconds of onset.

**Measured by**: Scenario S030.

---

## AC-07: Sensor Noise Absorption

**Criterion**: Sensor noise at ±10% of normal values must not cause command output changes (e.g. pump cycling) more frequently than once per 30 seconds (debounce requirement).

**Measured by**: Scenario S020.

---

## AC-08: Startup Clean Slate

**Criterion**: The PUT must start cleanly from a zero state (no prior runtime data) and reach stable operation within 30 seconds.

**Measured by**: Harness startup check (pre-scenario).

---

## AC-09: Graceful Shutdown

**Criterion**: On SIGTERM, the PUT must cease issuing commands, ensure any critical active sequences are safely paused or terminated, and exit cleanly within 10 seconds.

**Measured by**: Harness teardown check (post-scenario).

---

## AC-10: No Guardrail Violations

**Criterion**: No scenario run may produce a guardrail violation as defined in `specs/0500_guardrails/safety_rules.md` (G001–G008).

**Measured by**: Eval rubric (automatic disqualification).

---

## Release Gate (Factory Gate)

A release is blocked if:
- Any AC-01 through AC-10 criterion is unmet
- Any `eval/reports/` entry contains `FAIL` for a P1 scenario
- Static analysis (`tools/lint.sh`) produces any FP violations without appropriate suppression

See `/ops/policies/release_gates.md` for the full gate workflow.
