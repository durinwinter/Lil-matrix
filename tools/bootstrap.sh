#!/usr/bin/env bash
# bootstrap.sh — Set up durins-forge development environment
set -euo pipefail

echo "⚒️  durins-forge bootstrap"
echo ""

# Check Python
python3 --version || { echo "ERROR: Python 3.10+ required"; exit 1; }

# Check pip
pip3 --version || { echo "ERROR: pip3 required"; exit 1; }

# Install harness dependencies
echo "Installing harness Python dependencies..."
pip3 install -r harness/requirements.txt --quiet

# Install eval dependencies
echo "Installing eval Python dependencies..."
pip3 install pyyaml --quiet

# Create required directories
mkdir -p eval/reports
mkdir -p twin/data/synthetic
touch twin/data/synthetic/.gitkeep
touch harness/observability/prometheus_rules/.gitkeep
touch harness/observability/grafana_dashboards/.gitkeep

# Make runner scripts executable
chmod +x harness/runner/run_scenarios.sh harness/runner/run_one.sh tools/lint.sh

# Check for Factorio
if command -v factorio &>/dev/null; then
    echo "✓ Factorio found: $(factorio --version 2>&1 | head -1)"
else
    echo "⚠  Factorio not found in PATH"
    echo "   For Factorio scenarios, set FACTORIO_BIN to the Factorio executable"
    echo "   API-only scenarios (S100, S110) will still work without Factorio"
fi

# Check for yq (optional, for matrix parsing)
if command -v yq &>/dev/null; then
    echo "✓ yq found"
else
    echo "  yq not found — using Python yaml fallback (OK)"
fi

echo ""
echo "✅ Bootstrap complete!"
echo ""
echo "Next steps:"
echo "  • Run contract conformance: ./harness/runner/run_scenarios.sh --filter-priority P1"
echo "  • Run single scenario:      ./harness/runner/run_one.sh S010"
echo "  • Score a report:           python3 eval/score.py eval/reports/<report>.json"
