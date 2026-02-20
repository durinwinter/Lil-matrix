#!/usr/bin/env bash
# lint.sh — Static analysis for forbidden patterns
# Usage: ./tools/lint.sh [source_dir]
#   source_dir defaults to FENDTASTIC_SRC env var or ../fendtastic
set -euo pipefail

SRC="${FENDTASTIC_SRC:-../fendtastic}"
FAIL=0

echo "⚒️  durins-forge static analysis"
echo "Source: ${SRC}"
echo ""

check() {
    local rule="$1"
    local description="$2"
    local pattern="$3"
    local dir="${4:-$SRC}"

    count=$(grep -rn "$pattern" "$dir/src" "$dir/lib" 2>/dev/null | grep -v "# noqa: ${rule}" | wc -l || true)
    if [ "$count" -gt 0 ]; then
        echo "  ✗ ${rule}: ${description} (${count} occurrence(s))"
        grep -rn "$pattern" "$dir/src" "$dir/lib" 2>/dev/null | grep -v "# noqa: ${rule}" | head -5 || true
        FAIL=$((FAIL + 1))
    else
        echo "  ✓ ${rule}: ${description}"
    fi
}

check "FP001" "No sleep()-based timing" "time\.sleep\|asyncio\.sleep(0)" "$SRC"
check "FP002" "No silent bare exception swallow" "except.*:\s*$\|except Exception:\s*pass" "$SRC"
check "FP003" "No tight polling loops" "while True:" "$SRC"
check "FP006" "No hardcoded register literals" "[A-Z_]*REGISTER\s*=\s*[0-9]" "$SRC"

echo ""
if [ "$FAIL" -gt 0 ]; then
    echo "❌ Lint: ${FAIL} violation(s) found"
    echo "   Suppress with trailing comment: # noqa: FPxxx <justification>"
    exit 1
else
    echo "✅ Lint: clean"
    exit 0
fi
