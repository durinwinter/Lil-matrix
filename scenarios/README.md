# ⚠️ SCENARIOS — HOLDOUT DIRECTORY

## THIS DIRECTORY IS NOT AGENT-READABLE

The `/scenarios/` directory contains **behavioral holdout evaluations** for fendtastic. These scenarios are the authoritative pass/fail truth for the factory.

**Coding agents must never have read access to this directory during development.**

### Why

Scenarios function as a machine-learning-style holdout set. If the coding agent can read the scenarios, it can (intentionally or not) optimise code to pass the scenarios rather than building correct software. This defeats the entire purpose of behavior-driven evaluation.

### Enforcement

- CI/CD pipeline does **not** expose this directory to the agent working context
- Branch protection rules prevent agent-authored commits from modifying `/scenarios/`
- Human review is required for any changes to scenario files
- Scenario artifacts (world saves, telemetry logs) are downloaded only at CI runtime from protected storage

### Who Can Modify Scenarios

Only humans with maintainer access to durins-forge may:
- Add new scenarios
- Modify pass/fail criteria
- Change world saves
- Update the scenario matrix

### Structure

```
scenarios/
  factorio/
    worlds/         ← Factorio save files (.zip)
    runs/           ← Scenario execution matrix
    specs/          ← Human-readable scenario definitions
  api/              ← Protocol conformance scenarios
```
