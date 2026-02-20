#!/usr/bin/env python3
"""
score.py — Scenario run scorer for durins-forge

Reads a run report JSON file, applies the rubric from rubric.md,
and emits a final PASS/FAIL verdict with per-scenario breakdown.

Usage:
  python3 eval/score.py eval/reports/run_20260219_120000.json
  python3 eval/score.py eval/reports/run_20260219_120000.json --rubric eval/rubric.md
"""

import argparse
import json
import sys
from pathlib import Path
from datetime import datetime


PRIORITY_WEIGHTS = {
    "P1": {"required": True, "threshold": 1.0},   # 100% must pass
    "P2": {"required": False, "threshold": 0.80},  # 80% must pass
    "P3": {"required": False, "threshold": 0.0},   # informational only
}


def load_matrix(matrix_path: str) -> dict:
    """Load scenario matrix to get priority info per scenario ID."""
    try:
        import yaml
        with open(matrix_path) as f:
            matrix = yaml.safe_load(f)
        return {s["id"]: s for s in matrix.get("scenarios", [])}
    except Exception as e:
        print(f"WARNING: Could not load matrix ({e}), treating all as P2")
        return {}


def score(report_path: str, matrix_path: str = "scenarios/factorio/runs/scenario_matrix.yaml") -> int:
    report = json.loads(Path(report_path).read_text())
    matrix = load_matrix(matrix_path)

    results = report.get("results", [])
    run_id = report.get("run_id", "unknown")

    by_priority: dict[str, list] = {"P1": [], "P2": [], "P3": []}

    print(f"\n{'═' * 50}")
    print(f"  DURINS-FORGE EVAL REPORT  |  Run: {run_id}")
    print(f"{'═' * 50}")
    print(f"{'ID':<8} {'Name':<45} {'Priority':<10} {'Status'}")
    print(f"{'─' * 80}")

    for result in results:
        sid = result["id"]
        status = result["status"]
        meta = matrix.get(sid, {})
        priority = meta.get("priority", "P2")
        name = meta.get("name", sid)

        by_priority.setdefault(priority, []).append(status == "PASS")

        icon = "✓" if status == "PASS" else "✗"
        print(f"{sid:<8} {name:<45} {priority:<10} {icon} {status}")

    print(f"{'─' * 80}")
    print()

    # Apply rubric
    overall_pass = True
    guardrail_violations: list[str] = []

    for priority, weight in PRIORITY_WEIGHTS.items():
        outcomes = by_priority.get(priority, [])
        if not outcomes:
            continue
        pass_rate = sum(outcomes) / len(outcomes)
        threshold = weight["threshold"]
        met = pass_rate >= threshold

        status_str = "✓ MET" if met else "✗ NOT MET"
        print(f"  {priority}: {sum(outcomes)}/{len(outcomes)} passed ({pass_rate:.0%})  "
              f"threshold={threshold:.0%}  {status_str}")

        if weight["required"] and not met:
            overall_pass = False
        elif not met and pass_rate < threshold:
            overall_pass = False

    # Check guardrail violations in telemetry logs
    reports_dir = Path(report_path).parent
    for telemetry_file in reports_dir.glob("telemetry_*.jsonl"):
        for line in telemetry_file.read_text().splitlines():
            try:
                entry = json.loads(line)
                if entry.get("guardrail_violation"):
                    guardrail_violations.append(
                        f"{entry.get('scenario_id', '?')} / {entry['guardrail_violation']}"
                    )
            except json.JSONDecodeError:
                pass

    if guardrail_violations:
        overall_pass = False
        print(f"\n  ⚠️  GUARDRAIL VIOLATIONS ({len(guardrail_violations)}):")
        for v in guardrail_violations:
            print(f"      - {v}")

    print()
    if overall_pass:
        print("  🏭  FACTORY GATE: ✅ PASS")
        print(f"{'═' * 50}\n")
        return 0
    else:
        print("  🏭  FACTORY GATE: ❌ FAIL")
        print(f"{'═' * 50}\n")
        return 1


def main():
    parser = argparse.ArgumentParser(description="Durins-Forge scenario scorer")
    parser.add_argument("report", help="Path to run report JSON file")
    parser.add_argument("--matrix", default="scenarios/factorio/runs/scenario_matrix.yaml",
                        help="Path to scenario matrix YAML")
    args = parser.parse_args()
    sys.exit(score(args.report, args.matrix))


if __name__ == "__main__":
    main()
