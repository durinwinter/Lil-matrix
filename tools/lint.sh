#!/usr/bin/env bash
# lint.sh — Static analysis for forbidden patterns in a Product Under Test
# Usage: ./tools/lint.sh [source_dir]
#   source_dir defaults to PUT_SRC env var or ../put
set -euo pipefail

SRC="${PUT_SRC:-../put}"
FAIL=0

echo "⚒️  durins-forge static analysis"
echo "Source: ${SRC}"
echo ""

if [ ! -d "$SRC" ]; then
    echo "ERROR: Source directory ${SRC} not found."
    exit 1
fi

check() {
    local rule="$1"
    local description="$2"
    local pattern="$3"
    local dir="${4:-$SRC}"

    # Search in src, lib, and app directories if they exist
    local targets=()
    for d in "src" "lib" "app" "backend"; do
        if [ -d "$dir/$d" ]; then
            targets+=("$dir/$d")
        fi
    done

    if [ ${#targets[@]} -eq 0 ]; then
        targets=("$dir")
    fi

    count=$(grep -rn "$pattern" "${targets[@]}" 2>/dev/null | grep -v "# noqa: ${rule}" | wc -l || true)
    if [ "$count" -gt 0 ]; then
        echo "  ✗ ${rule}: ${description} (${count} occurrence(s))"
        grep -rn "$pattern" "${targets[@]}" 2>/dev/null | grep -v "# noqa: ${rule}" | head -5 || true
        FAIL=$((FAIL + 1))
    else
        echo "  ✓ ${rule}: ${description}"
    fi
}

check "FP001" "No sleep()-based timing" "time\.sleep\|asyncio\.sleep(0)" "$SRC"
check "FP002" "No silent bare exception swallow" "except.*:\s*$\|except Exception:\s*pass" "$SRC"
check "FP003" "No tight polling loops" "while True:" "$SRC"
check "FP006" "No hardcoded field/register identifiers" "[A-Z_]*REGISTER\s*=\s*[0-9]\|[A-Z_]*PEA_ID\s*=\s*\"" "$SRC"

echo ""
if [ "$FAIL" -gt 0 ]; then
    echo "❌ Lint: ${FAIL} violation(s) found"
    echo "   Suppress with trailing comment: # noqa: FPxxx <justification>"
    exit 1
else
    echo "✅ Lint: clean"
    exit 0
fi
