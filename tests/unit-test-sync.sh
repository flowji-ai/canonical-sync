#!/usr/bin/env bash
#
# Unit tests for canonical-sync.sh
#

set -e

# Get script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
SOURCE_REPO="$( cd "$SCRIPT_DIR/.." && pwd )"

# Source test helpers
source "$SCRIPT_DIR/test-helpers.sh"

test_header "Canonical Sync - Unit Tests (canonical-sync.sh)"

# Create test sandbox
SANDBOX=$(create_test_sandbox "unit-sync")
echo "Test sandbox: $SANDBOX"

# Test 1: Fails without config
test_section "Test 1: Error when no config file"

mkdir -p "$SANDBOX/no-config"
cd "$SANDBOX/no-config"

assert_failure "bash '$SOURCE_REPO/.flowji/tools/canonical-sync/canonical-sync.sh' 2>&1" "Fails without config file"

# Test 2: Fails without canonical directory
test_section "Test 2: Error when no canonical directory"

mkdir -p "$SANDBOX/no-canonical"
cd "$SANDBOX/no-canonical"

# Create config but no canonical dir
cp "$SOURCE_REPO/.flowji/tools/canonical-sync/config/default-agents.json" "$SANDBOX/no-canonical/.canonical-sync-config.json"
# Note: we need to put config in the right place
mkdir -p ".canonical"
mv ".canonical-sync-config.json" ".canonical/sync-config.json"

assert_failure "bash '$SOURCE_REPO/.flowji/tools/canonical-sync/canonical-sync.sh' 2>&1" "Fails without canonical skills directory"

# Test 3: Handles empty skills directory
test_section "Test 3: Handles empty skills directory gracefully"

mkdir -p "$SANDBOX/empty-skills/.canonical/skills"
cd "$SANDBOX/empty-skills"

cp "$SOURCE_REPO/.flowji/tools/canonical-sync/config/default-agents.json" ".canonical/sync-config.json"

assert_success "bash '$SOURCE_REPO/.flowji/tools/canonical-sync/canonical-sync.sh'" "Succeeds with empty skills directory"

# Test 4: Skip invalid skill directories
test_section "Test 4: Skip invalid skill directories"

mkdir -p "$SANDBOX/invalid-skills/.canonical/skills"
cd "$SANDBOX/invalid-skills"

cp "$SOURCE_REPO/.flowji/tools/canonical-sync/config/default-agents.json" ".canonical/sync-config.json"

# Create invalid skill (missing SKILL.md)
mkdir -p ".canonical/skills/invalid-skill"
echo "No SKILL.md here" > ".canonical/skills/invalid-skill/README.md"

# Create valid skill
mkdir -p ".canonical/skills/valid-skill"
echo "# Valid" > ".canonical/skills/valid-skill/SKILL.md"

# Enable claude
jq '.agents.claude.enabled = true' .canonical/sync-config.json > .canonical/sync-config.json.tmp
mv .canonical/sync-config.json.tmp .canonical/sync-config.json

mkdir -p ".claude/skills"

bash "$SOURCE_REPO/.flowji/tools/canonical-sync/canonical-sync.sh" > /dev/null 2>&1

assert_dir_exists ".claude/skills/valid-skill" "Valid skill synced"
assert_dir_not_exists ".claude/skills/invalid-skill" "Invalid skill skipped"

# Test 5: Verbose flag
test_section "Test 5: Verbose flag shows detailed output"

mkdir -p "$SANDBOX/verbose-test/.canonical/skills"
cd "$SANDBOX/verbose-test"

cp "$SOURCE_REPO/.flowji/tools/canonical-sync/config/default-agents.json" ".canonical/sync-config.json"

OUTPUT=$(bash "$SOURCE_REPO/.flowji/tools/canonical-sync/canonical-sync.sh" --verbose 2>&1)

assert_contains "$OUTPUT" "Reading configuration" "Verbose output shows configuration read"

# Test 6: Skip when no agents enabled
test_section "Test 6: Nothing to do when no agents enabled"

mkdir -p "$SANDBOX/no-agents/.canonical/skills/test-skill"
cd "$SANDBOX/no-agents"
echo "# Test" > ".canonical/skills/test-skill/SKILL.md"

cp "$SOURCE_REPO/.flowji/tools/canonical-sync/config/default-agents.json" ".canonical/sync-config.json"

OUTPUT=$(bash "$SOURCE_REPO/.flowji/tools/canonical-sync/canonical-sync.sh" 2>&1)

assert_contains "$OUTPUT" "No agents enabled" "Reports no agents enabled"

# Test 7: Manifest is created correctly
test_section "Test 7: Manifest file creation"

mkdir -p "$SANDBOX/manifest-test/.canonical/skills/test-skill"
cd "$SANDBOX/manifest-test"
echo "# Test" > ".canonical/skills/test-skill/SKILL.md"

cp "$SOURCE_REPO/.flowji/tools/canonical-sync/config/default-agents.json" ".canonical/sync-config.json"
jq '.agents.claude.enabled = true' .canonical/sync-config.json > .canonical/sync-config.json.tmp
mv .canonical/sync-config.json.tmp .canonical/sync-config.json

mkdir -p ".claude/skills"

bash "$SOURCE_REPO/.flowji/tools/canonical-sync/canonical-sync.sh" > /dev/null 2>&1

assert_file_exists ".claude/skills/.canonical-sync-manifest.json" "Manifest file created"
assert_json_equals ".claude/skills/.canonical-sync-manifest.json" ".version" "1.0" "Manifest has correct version"
assert_json_equals ".claude/skills/.canonical-sync-manifest.json" ".skills[0]" "test-skill" "Manifest lists test-skill"

# Cleanup
cleanup_test_sandbox "$SANDBOX"

# Summary
test_summary
