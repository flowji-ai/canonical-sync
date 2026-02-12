#!/usr/bin/env bash
#
# Test helpers for canonical-sync test suite
#

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test counters
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

# Test result tracking
FAILED_TESTS=()

# Print test header
test_header() {
  echo ""
  echo "═══════════════════════════════════════════════════════════"
  echo "$1"
  echo "═══════════════════════════════════════════════════════════"
  echo ""
}

# Print test section
test_section() {
  echo ""
  echo "  ▶ $1"
}

# Assert command succeeds
assert_success() {
  local cmd="$1"
  local msg="${2:-Command should succeed}"

  TESTS_RUN=$((TESTS_RUN + 1))

  if eval "$cmd" > /dev/null 2>&1; then
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "  ${GREEN}✓${NC} $msg"
    return 0
  else
    TESTS_FAILED=$((TESTS_FAILED + 1))
    FAILED_TESTS+=("$msg")
    echo -e "  ${RED}✗${NC} $msg"
    echo "     Command: $cmd"
    return 1
  fi
}

# Assert command fails
assert_failure() {
  local cmd="$1"
  local msg="${2:-Command should fail}"

  TESTS_RUN=$((TESTS_RUN + 1))

  if ! eval "$cmd" > /dev/null 2>&1; then
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "  ${GREEN}✓${NC} $msg"
    return 0
  else
    TESTS_FAILED=$((TESTS_FAILED + 1))
    FAILED_TESTS+=("$msg")
    echo -e "  ${RED}✗${NC} $msg"
    echo "     Command: $cmd"
    return 1
  fi
}

# Assert file exists
assert_file_exists() {
  local file="$1"
  local msg="${2:-File should exist: $file}"

  TESTS_RUN=$((TESTS_RUN + 1))

  if [[ -f "$file" ]]; then
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "  ${GREEN}✓${NC} $msg"
    return 0
  else
    TESTS_FAILED=$((TESTS_FAILED + 1))
    FAILED_TESTS+=("$msg")
    echo -e "  ${RED}✗${NC} $msg"
    return 1
  fi
}

# Assert file does not exist
assert_file_not_exists() {
  local file="$1"
  local msg="${2:-File should not exist: $file}"

  TESTS_RUN=$((TESTS_RUN + 1))

  if [[ ! -f "$file" ]]; then
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "  ${GREEN}✓${NC} $msg"
    return 0
  else
    TESTS_FAILED=$((TESTS_FAILED + 1))
    FAILED_TESTS+=("$msg")
    echo -e "  ${RED}✗${NC} $msg"
    return 1
  fi
}

# Assert directory exists
assert_dir_exists() {
  local dir="$1"
  local msg="${2:-Directory should exist: $dir}"

  TESTS_RUN=$((TESTS_RUN + 1))

  if [[ -d "$dir" ]]; then
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "  ${GREEN}✓${NC} $msg"
    return 0
  else
    TESTS_FAILED=$((TESTS_FAILED + 1))
    FAILED_TESTS+=("$msg")
    echo -e "  ${RED}✗${NC} $msg"
    return 1
  fi
}

# Assert directory does not exist
assert_dir_not_exists() {
  local dir="$1"
  local msg="${2:-Directory should not exist: $dir}"

  TESTS_RUN=$((TESTS_RUN + 1))

  if [[ ! -d "$dir" ]]; then
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "  ${GREEN}✓${NC} $msg"
    return 0
  else
    TESTS_FAILED=$((TESTS_FAILED + 1))
    FAILED_TESTS+=("$msg")
    echo -e "  ${RED}✗${NC} $msg"
    return 1
  fi
}

# Assert string contains substring
assert_contains() {
  local haystack="$1"
  local needle="$2"
  local msg="${3:-String should contain: $needle}"

  TESTS_RUN=$((TESTS_RUN + 1))

  if [[ "$haystack" == *"$needle"* ]]; then
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "  ${GREEN}✓${NC} $msg"
    return 0
  else
    TESTS_FAILED=$((TESTS_FAILED + 1))
    FAILED_TESTS+=("$msg")
    echo -e "  ${RED}✗${NC} $msg"
    return 1
  fi
}

# Assert JSON field equals value
assert_json_equals() {
  local file="$1"
  local jq_query="$2"
  local expected="$3"
  local msg="${4:-JSON field should equal expected value}"

  TESTS_RUN=$((TESTS_RUN + 1))

  local actual=$(jq -r "$jq_query" "$file" 2>/dev/null)

  if [[ "$actual" == "$expected" ]]; then
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "  ${GREEN}✓${NC} $msg"
    return 0
  else
    TESTS_FAILED=$((TESTS_FAILED + 1))
    FAILED_TESTS+=("$msg")
    echo -e "  ${RED}✗${NC} $msg"
    echo "     Expected: $expected"
    echo "     Got: $actual"
    return 1
  fi
}

# Print test summary
test_summary() {
  echo ""
  echo "═══════════════════════════════════════════════════════════"
  echo "Test Summary"
  echo "═══════════════════════════════════════════════════════════"
  echo ""
  echo "  Total tests:  $TESTS_RUN"
  echo -e "  ${GREEN}Passed:       $TESTS_PASSED${NC}"

  if [[ $TESTS_FAILED -gt 0 ]]; then
    echo -e "  ${RED}Failed:       $TESTS_FAILED${NC}"
    echo ""
    echo "Failed tests:"
    for test in "${FAILED_TESTS[@]}"; do
      echo -e "  ${RED}✗${NC} $test"
    done
  fi

  echo ""

  if [[ $TESTS_FAILED -eq 0 ]]; then
    echo -e "${GREEN}All tests passed!${NC}"
    return 0
  else
    echo -e "${RED}Some tests failed!${NC}"
    return 1
  fi
}

# Create a test sandbox directory
create_test_sandbox() {
  local name="$1"
  local sandbox="/tmp/canonical-sync-test-$name-$$"
  rm -rf "$sandbox"
  mkdir -p "$sandbox"
  echo "$sandbox"
}

# Clean up test sandbox
cleanup_test_sandbox() {
  local sandbox="$1"
  if [[ -d "$sandbox" && "$sandbox" == /tmp/canonical-sync-test-* ]]; then
    rm -rf "$sandbox"
  fi
}
