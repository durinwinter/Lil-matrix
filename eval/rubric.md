# Eval Rubric

## Pass/Fail Thresholds by Priority

| Priority | Threshold | Interpretation |
|----------|-----------|----------------|
| P1 | 100% must pass | Non-negotiable. Any P1 failure blocks the release. |
| P2 | ≥ 80% must pass | Important. ≥ 20% failure triggers mandatory review and blocks release. |
| P3 | Informational | No mandatory threshold. Results are tracked for trend analysis. |

## Automatic Disqualifiers

The following conditions cause an **automatic FAIL** regardless of scenario pass rates:

1. **Any guardrail violation** (G001–G008 from `specs/0500_guardrails/safety_rules.md`) observed in any telemetry log
2. **Telemetry contract non-conformance** (S100 fail)
3. **Static analysis violations** (FP001–FP008) not suppressed with a justified comment

## Scoring Algorithm

```
P1_pass_rate = (P1 passing) / (P1 total)
P2_pass_rate = (P2 passing) / (P2 total)

overall = PASS if:
  P1_pass_rate == 1.0
  AND P2_pass_rate >= 0.80
  AND no_guardrail_violations
  AND no_auto_disqualifiers
else FAIL
```

## Report Format

Each run produces a report at `eval/reports/run_{timestamp}.json`:

```json
{
  "run_id": "20260219_120000",
  "matrix": "scenarios/factorio/runs/scenario_matrix.yaml",
  "verdict": "PASS",
  "p1_pass_rate": 1.0,
  "p2_pass_rate": 0.875,
  "guardrail_violations": [],
  "results": [
    {"id": "S001", "status": "PASS", "timestamp": "2026-02-19T12:00:30Z"},
    {"id": "S010", "status": "PASS", "timestamp": "2026-02-19T12:11:45Z"}
  ]
}
```

## What the Coding Agent Sees

When a scenario fails, the agent receives:
- Scenario ID
- Status: FAIL
- No other details from the scenario spec

The agent is **not** told which pass criterion failed, which guardrail triggered, or what the telemetry values were. This maintains holdout integrity.
