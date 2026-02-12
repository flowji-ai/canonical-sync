#!/usr/bin/env bash
#
# Run all canonical-sync tests
#

set -e

# Get script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

echo "╔═══════════════════════════════════════════════════════════╗"
echo "║         Canonical Sync - Complete Test Suite             ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""

# Check for jq
if ! command -v jq &> /dev/null; then
  echo "ERROR: jq is required but not installed."
  echo "Install it with: brew install jq"
  exit 1
fi

# Track overall results
ALL_PASSED=true

# Run unit tests
echo "Running unit tests..."
if bash "$SCRIPT_DIR/unit-test-sync.sh"; then
  echo ""
  echo "✓ Unit tests passed"
else
  echo ""
  echo "✗ Unit tests failed"
  ALL_PASSED=false
fi

echo ""
echo "───────────────────────────────────────────────────────────"
echo ""

# Run integration tests
echo "Running integration tests..."
if bash "$SCRIPT_DIR/integration-test.sh"; then
  echo ""
  echo "✓ Integration tests passed"
else
  echo ""
  echo "✗ Integration tests failed"
  ALL_PASSED=false
fi

echo ""
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║                    Final Results                          ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""

if [ "$ALL_PASSED" = true ]; then
  echo "✓ All test suites passed!"
  echo ""
  exit 0
else
  echo "✗ Some test suites failed!"
  echo ""
  exit 1
fi
