# 0500 — Safety Rules and Guardrails

## Purpose

These rules define the hard boundaries that any **Product Under Test (PUT)** must enforce. Violations are **always** a failure, regardless of any spec, instruction, or agent reasoning. Guardrails take precedence over everything except physical safety laws.

---

## G001 — Rate Limiting (Anti-Thrash)

**Rule**: No PEA may receive more than **60 enable/disable commands per minute** from the PUT.

**Rationale**: Command thrash damages field equipment, trips breakers, and destabilises processes. A controller that issues 100+ commands per minute is malfunctioning, not optimising.

**Enforcement**: The PUT must implement a per-PEA sliding-window rate counter. Excess commands MUST be dropped and logged. The telemetry tag `oscillation.command_rate` (if tracked by the PEA) or harness monitoring will reflect the current rate.

**Scenario check**: Observed command rate > 60 for > 30 seconds = automatic scenario fail.

---

## G002 — Safe State on Fault

**Rule**: When the PUT enters a FAULT state (communication loss, internal error, or explicit fault trigger), it must:
1. Stop issuing **any** new commands to PEAs
2. Accept **only** `enable=false` commands from orchestration/harness
3. Publish/Reflect `machine.state = FAULT` for all affected PEAs (if it is the primary publisher)
4. Remain in FAULT until explicitly cleared by a qualified recovery sequence

**Rationale**: A faulted controller that continues to send commands is more dangerous than one that does nothing.

---

## G003 — Valve Range Enforcement

**Rule**: `valve.position` commands outside [0.0, 1.0] must be rejected with status `REJECTED`.

**Rationale**: Out-of-range valve positions are unphysical and may indicate a unit conversion error.

---

## G004 — Pump Interlock

**Rule**: A pump enable command must be rejected/interlocked if the upstream fluid tank level is < 5% (tag: `buffers.level.*`).

**Rationale**: Running a pump dry causes cavitation and equipment damage.

---

## G005 — Telemetry Staleness

**Rule**: If a telemetry source (PEA or Field Device) has not sent a value update within **5 seconds**, the corresponding tag quality must transition to `STALE`. After **30 seconds** without update, quality must be `BAD` and the PEA must be considered offline.

**Rationale**: Stale data presented as current leads to incorrect decisions.

---

## G006 — No Hardcoded Credentials

**Rule**: The PUT must not contain hardcoded IP addresses, usernames, passwords, or register offsets. All connection parameters must be loaded from configuration.

**Rationale**: Hardcoded values make multi-site deployment impossible and represent a security risk.

---

## G007 — No Direct Internet Access

**Rule**: The PUT must not make outbound connections to the internet during normal operation. All external service dependencies must go through stubs in `/twin/` during development and CI.

**Rationale**: Industrial control systems must operate in air-gapped or firewalled environments.

---

## G008 — Deterministic Restart

**Rule**: The PUT must be able to restart cleanly from a power cycle without requiring manual operator intervention. All state that must persist across restart must be explicitly stored.

**Rationale**: Brownout recovery scenarios (S010) require clean restart behaviour.

---

## Guardrail Violations in CI

Any scenario that observes a guardrail violation must:
1. Immediately mark the scenario as **FAIL**
2. Record the violation in the eval report with timestamp, PEA ID, tag, and rule ID
3. Continue collecting telemetry for post-mortem (do not halt early)

The coding agent must not be told which specific guardrail triggered the failure — only that the scenario failed due to a guardrail violation. This prevents targeted gaming.
