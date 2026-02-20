# 0500 — Forbidden Patterns

## Purpose

These are implementation patterns that are **explicitly prohibited** in the Product Under Test (PUT), regardless of whether they appear to work. The coding agent must not use them. The eval harness will scan for them in CI.

---

## FP001 — Sleeping to Fix Timing Problems

```python
# FORBIDDEN
time.sleep(2)  # wait for device to respond
```

**Why**: Sleep-based synchronisation is non-deterministic and fails under load. Use timeouts with retry logic and exponential backoff instead.

---

## FP002 — Catching All Exceptions Silently

```python
# FORBIDDEN
try:
    command()
except Exception:
    pass
```

**Why**: Silent exception swallowing hides hardware failures. All exceptions must be logged and reflected in telemetry quality where applicable.

---

## FP003 — Polling with Tight Loops

```python
# FORBIDDEN
while True:
    read_data()
    # no sleep, no yield, no await
```

**Why**: Tight polling saturates CPU and network, and starves other coroutines. Use asyncio, scheduled tasks, or event-driven patterns.

---

## FP004 — Mutable Global State for Process Data

```python
# FORBIDDEN
GLOBAL_TAG_STORE = {}
def update_tag(tag, value):
    GLOBAL_TAG_STORE[tag] = value
```

**Why**: Unsynchronised global state causes race conditions under concurrent access. Use a proper state store with locking, thread-safe primitives, or an actor model.

---

## FP005 — Ignoring Quality Flags

```python
# FORBIDDEN
value = get_tag("power.net_available").value  # ignoring .quality
```

**Why**: Acting on `BAD` or `STALE` quality values as if they were `GOOD` is a process hazard. Quality must be checked before use.

---

## FP006 — Hardcoded Field Identifiers in Source

```python
# FORBIDDEN
CRUDE_OIL_LEVEL_REGISTER = 40001
CRUDE_OIL_PEA_ID = "crude_separator_01"
```

**Why**: Field identifiers (registers, PEA IDs, Zenoh keys) vary by site. They must be loaded from configuration, not embedded in code.

---

## FP007 — Test-Specific Code Paths in Production

```python
# FORBIDDEN
if os.getenv("TESTING"):
    skip_interlock()
```

**Why**: Test-specific branches in production code mean the tests are not testing the real system. Interlocks and safety logic must work in all environments.

---

## FP008 — Writing to `/scenarios/` at Runtime

Any code, script, or CI step that writes to the `/scenarios/` directory during agent work phases is **categorically forbidden**. The holdout set must never be modified by the system under evaluation.

---

## Static Analysis

The following checks are run in CI via `/tools/lint.sh`:

| Rule | Check |
|------|-------|
| FP001 | `time\.sleep` or equivalent in PUT source |
| FP002 | Bare `except Exception: pass` pattern |
| FP003 | `while True:` without sleep/await |
| FP006 | Hardcoded identifiers/literals for field mappings |

Violations block the Factory Gate. False positives can be suppressed with `# noqa: FPxxx` plus a justification comment, subject to human review.
