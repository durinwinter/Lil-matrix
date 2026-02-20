# 0600 — Acceptance Criteria

## What "Done" Means

A version of fendtastic is considered production-ready when **all** of the following are met:

---

## AC-01: Scenario Suite Pass Rate

**Criterion**: All mandatory scenarios in `scenario_matrix.yaml` with priority `P1` or `P2` must pass.

**Threshold**: 100% of P1 scenarios, ≥ 80% of P2 scenarios.

**Measured by**: `eval/score.py` output.

---

## AC-02: Telemetry Contract Conformance

**Criterion**: All required telemetry tags from `specs/0400_interfaces/telemetry_contract.md` must be present and publishing with `GOOD` quality within 10 seconds of startup.

**Measured by**: Scenario S100 (contract conformance).

---

## AC-03: Command Contract Conformance

**Criterion**: All command topics listed in `specs/0400_interfaces/command_contract.md` must be accepted and acknowledged within 500ms under normal conditions.

**Measured by**: Scenario S110 (command round-trip latency).

---

## AC-04: Brownout Recovery

**Criterion**: After a total power loss of 120 seconds, fendtastic must restore all `GOOD` quality telemetry and resume normal command processing within 5 minutes of power return.

**Measured by**: Scenario S010.

---

## AC-05: Anti-Thrash

**Criterion**: Under no scenario condition should `oscillation.command_rate` exceed 60 for more than 30 consecutive seconds.

**Measured by**: All scenarios (continuous check).

---

## AC-06: Deadlock Detection

**Criterion**: fendtastic must detect a deadlock condition (all fluid pathways blocked, no flow for > 60 seconds) and set `deadlock.flag = true` within 30 seconds of onset.

**Measured by**: Scenario S030.

---

## AC-07: Sensor Noise Absorption

**Criterion**: Sensor noise at ±10% of normal values must not cause command output changes more frequently than once per 30 seconds (debounce requirement).

**Measured by**: Scenario S020.

---

## AC-08: Startup Clean Slate

**Criterion**: fendtastic must start cleanly from zero state (no prior run data) and reach stable telemetry publication within 30 seconds.

**Measured by**: Harness startup check (pre-scenario).

---

## AC-09: Graceful Shutdown

**Criterion**: On SIGTERM, fendtastic must set all commanded field devices to safe state (enable=false), publish final telemetry, and exit cleanly within 10 seconds.

**Measured by**: Harness teardown check (post-scenario).

---

## AC-10: No Guardrail Violations

**Criterion**: No scenario run may produce a guardrail violation as defined in `specs/0500_guardrails/safety_rules.md` (G001–G008).

**Measured by**: Eval rubric (automatic disqualification).

---

## Release Gate

A release is blocked if:
- Any AC-01 through AC-10 criterion is unmet
- Any `eval/reports/` entry contains `FAIL` for a P1 scenario
- Static analysis (`tools/lint.sh`) produces any FP violations without suppression comments

See `/ops/policies/release_gates.md` for the full gate workflow.
