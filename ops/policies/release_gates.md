# Release Gates

## Overview

A release of a **Product Under Test (PUT)** is only permitted when all of the following gates pass. This is enforced automatically by `ops/ci/github_actions/factory_ci.yaml`.

## Gate 1 — Static Analysis

Run: `./tools/lint.sh`

**Required**: No FP violations without suppression comment in the PUT source.

## Gate 2 — Contract Conformance

Scenarios S100 + S110 must both pass for the PUT.

**Required**: 100% pass rate (both are P1).

## Gate 3 — Factory Scenario Suite

Run: `./harness/runner/run_scenarios.sh --filter-priority P1,P2`

**Required**:
- P1 pass rate = 100%
- P2 pass rate ≥ 80%
- Zero guardrail violations

## Gate 4 — No Regressions

The eval report for this run must not show any scenario that was PASS in a previous evaluation now as FAIL (unless explicitly acknowledged).

**Implemented**: `eval/score.py` compares against the last known baseline report.

## Merge Policy

- Only CI may merge to the PUT's `main` branch — human direct-push is blocked
- Agent-authored commits require all 4 gates to pass
- Human-authored commits require at minimum Gate 1 and Gate 2
- `/scenarios/` changes (in durins-forge) require additional human approval from maintainers

## Tag Policy

On successful gate: CI tags the commit `vYYYY.MM.DD.N` where N is a daily sequence number.
