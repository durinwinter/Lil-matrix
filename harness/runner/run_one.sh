#!/usr/bin/env bash
# run_one.sh — Run a single scenario against a configurable Product Under Test
# Usage: PUT_CMD="<command>" ./harness/runner/run_one.sh <SCENARIO_ID> [matrix.yaml]
#
# Environment variables:
#   PUT_CMD         Command to launch the product under test (required, or "none")
#   PUT_SITE        Zenoh site name (default: refinery_01)
#   ZENOH_ROUTER    Zenoh router address (default: tcp/127.0.0.1:7447)
#   MATRIX          Path to scenario matrix yaml
set -euo pipefail

SCENARIO_ID="${1:?Usage: PUT_CMD=<cmd> run_one.sh <SCENARIO_ID> [matrix.yaml]}"
MATRIX="${2:-scenarios/factorio/runs/scenario_matrix.yaml}"
PUT_CMD="${PUT_CMD:-}"
PUT_SITE="${PUT_SITE:-refinery_01}"
ZENOH_ROUTER="${ZENOH_ROUTER:-tcp/127.0.0.1:7447}"

echo "═══════════════════════════════════════════════════"
echo " durins-forge scenario runner"
echo " Scenario:  ${SCENARIO_ID}"
echo " PUT:       ${PUT_CMD:-<none>}"
echo " Site:      ${PUT_SITE}"
echo "═══════════════════════════════════════════════════"

# Extract scenario config from matrix
SCENARIO_CONFIG=$(python3 -c "
import yaml, sys, json
with open('${MATRIX}') as f:
    matrix = yaml.safe_load(f)
for s in matrix['scenarios']:
    if s['id'] == '${SCENARIO_ID}':
        print(json.dumps(s))
        sys.exit(0)
print('{}')
sys.exit(1)
") || { echo "ERROR: Scenario ${SCENARIO_ID} not found in ${MATRIX}"; exit 2; }

WORLD=$(echo "$SCENARIO_CONFIG" | python3 -c "import json,sys; d=json.load(sys.stdin); print(d.get('world') or '')")
SPEC=$(echo "$SCENARIO_CONFIG" | python3 -c "import json,sys; d=json.load(sys.stdin); print(d['spec'])")
DURATION=$(echo "$SCENARIO_CONFIG" | python3 -c "import json,sys; d=json.load(sys.stdin); print(d.get('duration_sim_min', 15))")
TIMEOUT=$(echo "$SCENARIO_CONFIG" | python3 -c "import json,sys; d=json.load(sys.stdin); print(d.get('timeout_real_s', 300))")

echo "Spec:     ${SPEC}"
echo "World:    ${WORLD:-<none — API/conformance scenario>}"
echo "Duration: ${DURATION} min sim / ${TIMEOUT} s real"
echo ""

PIDS=()
cleanup() {
    echo "Tearing down..."
    for pid in "${PIDS[@]}"; do kill "$pid" 2>/dev/null || true; done
    wait 2>/dev/null || true
}
trap cleanup EXIT

# ── Start Modbus stub ────────────────────────────────────────────
echo "[1/5] Starting Modbus stub..."
python3 twin/services/modbus_stub/modbus_stub.py \
    --config twin/services/modbus_stub/configs/oil_refinery_nominal.yaml \
    --port 5020 &
PIDS+=($!)
sleep 1

# ── Start OPC-UA stub (if Factorio world scenario) ───────────────
if [ -n "$WORLD" ]; then
    echo "[2/5] Starting OPC-UA stub..."
    python3 twin/services/opcua_stub/opcua_stub.py \
        --config twin/services/opcua_stub/configs/oil_refinery_opcua.yaml &
    PIDS+=($!)
    sleep 1

    echo "[3/5] Starting Factorio (headless, world: ${WORLD})..."
    ./harness/adapters/factorio_bridge/launch_headless.sh \
        "scenarios/factorio/worlds/${WORLD}" "$DURATION" &
    PIDS+=($!)
    sleep 2
else
    echo "[2/5] Skipping OPC-UA stub (API-only scenario)"
    echo "[3/5] Skipping Factorio (API-only scenario)"
fi

# ── Start Product Under Test ─────────────────────────────────────
if [ -n "$PUT_CMD" ] && [ "$PUT_CMD" != "none" ]; then
    echo "[4/5] Starting PUT: ${PUT_CMD}"
    eval "$PUT_CMD" &
    PIDS+=($!)
    sleep 2
else
    echo "[4/5] No PUT configured — harness-only run"
fi

# ── Run scenario controller ──────────────────────────────────────
echo "[5/5] Running scenario controller..."
TELEMETRY_OUT="eval/reports/telemetry_${SCENARIO_ID}_$(date +%s).jsonl"
timeout "$TIMEOUT" python3 harness/adapters/factorio_bridge/scenario_controller.py \
    --scenario "scenarios/${SPEC}" \
    --site     "$PUT_SITE" \
    --zenoh    "$ZENOH_ROUTER" \
    --telemetry-output "$TELEMETRY_OUT"
EXIT_CODE=$?

echo ""
if [ $EXIT_CODE -eq 0 ]; then
    echo "✓ ${SCENARIO_ID}: PASS"
else
    echo "✗ ${SCENARIO_ID}: FAIL (exit code ${EXIT_CODE})"
fi
exit $EXIT_CODE
