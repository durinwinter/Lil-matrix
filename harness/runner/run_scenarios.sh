#!/usr/bin/env bash
# run_scenarios.sh — Run the full scenario matrix
# Usage: ./harness/runner/run_scenarios.sh [matrix.yaml] [--filter-priority P1]
set -euo pipefail

MATRIX="${1:-scenarios/factorio/runs/scenario_matrix.yaml}"
PRIORITY_FILTER="${2:-}"
REPORT_DIR="eval/reports"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
REPORT_FILE="${REPORT_DIR}/run_${TIMESTAMP}.json"

mkdir -p "$REPORT_DIR"

echo "┌─────────────────────────────────────────┐"
echo "│         durins-forge scenario runner     │"
echo "└─────────────────────────────────────────┘"
echo "Matrix: ${MATRIX}"
echo "Report: ${REPORT_FILE}"
echo ""

# Parse scenario IDs from matrix (requires yq or python)
SCENARIO_IDS=$(python3 -c "
import yaml, sys
with open('${MATRIX}') as f:
    matrix = yaml.safe_load(f)
for s in matrix['scenarios']:
    priority = s.get('priority', 'P3')
    filter_p = '${PRIORITY_FILTER}'
    if filter_p and priority not in filter_p.split(','):
        continue
    print(s['id'])
")

PASS=0
FAIL=0
SKIP=0

echo '{"run_id": "'${TIMESTAMP}'", "matrix": "'${MATRIX}'", "results": [' > "$REPORT_FILE"
FIRST=true

for SCENARIO_ID in $SCENARIO_IDS; do
    echo "──────────────────────────────────────────"
    echo "Running: ${SCENARIO_ID}"

    RESULT=$(./harness/runner/run_one.sh "$SCENARIO_ID" "$MATRIX" 2>&1) || true
    EXIT_CODE=$?

    if [ $EXIT_CODE -eq 0 ]; then
        STATUS="PASS"
        PASS=$((PASS + 1))
        echo "  ✓ PASS: ${SCENARIO_ID}"
    else
        STATUS="FAIL"
        FAIL=$((FAIL + 1))
        echo "  ✗ FAIL: ${SCENARIO_ID}"
    fi

    if [ "$FIRST" = false ]; then
        echo "," >> "$REPORT_FILE"
    fi
    FIRST=false

    echo '{"id": "'${SCENARIO_ID}'", "status": "'${STATUS}'", "timestamp": "'$(date -u +%Y-%m-%dT%H:%M:%SZ)'"}' >> "$REPORT_FILE"
done

echo "]}" >> "$REPORT_FILE"

echo ""
echo "══════════════════════════════════════════"
echo "Results: PASS=${PASS}  FAIL=${FAIL}  SKIP=${SKIP}"
echo "Report:  ${REPORT_FILE}"
echo ""

python3 eval/score.py "${REPORT_FILE}"

if [ $FAIL -gt 0 ]; then
    echo "❌ FACTORY GATE: FAIL (${FAIL} scenario failures)"
    exit 1
else
    echo "✅ FACTORY GATE: PASS"
    exit 0
fi
