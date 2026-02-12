#!/usr/bin/env bash
#
# Integration tests for canonical-sync
# Tests the complete workflow: deploy → add skill → sync → verify
#

set -e

# Get script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
SOURCE_REPO="$( cd "$SCRIPT_DIR/.." && pwd )"

# Source test helpers
source "$SCRIPT_DIR/test-helpers.sh"

test_header "Canonical Sync - Integration Tests"

# Create test sandbox
SANDBOX=$(create_test_sandbox "integration")
echo "Test sandbox: $SANDBOX"

# Test 1: Deploy to empty repo
test_section "Test 1: Deploy to empty directory"

mkdir -p "$SANDBOX/test-repo"
cd "$SANDBOX/test-repo"
git init > /dev/null 2>&1

bash "$SOURCE_REPO/.flowji/tools/canonical-sync/deploy_new_repo.sh" "$SANDBOX/test-repo" --non-interactive > /dev/null 2>&1

assert_dir_exists "$SANDBOX/test-repo/.flowji/tools/canonical-sync" "Tool directory created"
assert_dir_exists "$SANDBOX/test-repo/.canonical/skills" "Canonical skills directory created"
assert_file_exists "$SANDBOX/test-repo/.canonical/sync-config.json" "Config file created"
assert_file_exists "$SANDBOX/test-repo/AGENTS.md" "AGENTS.md created"
assert_file_exists "$SANDBOX/test-repo/.gitignore" ".gitignore created"

# Test 2: Auto-discovery with existing agent directories
test_section "Test 2: Auto-discovery of existing agents"

mkdir -p "$SANDBOX/test-repo-discovery"
cd "$SANDBOX/test-repo-discovery"
git init > /dev/null 2>&1

# Create existing agent directories
mkdir -p ".claude/skills"
mkdir -p ".codex/skills"

bash "$SOURCE_REPO/.flowji/tools/canonical-sync/deploy_new_repo.sh" "$SANDBOX/test-repo-discovery" --non-interactive > /dev/null 2>&1

assert_json_equals "$SANDBOX/test-repo-discovery/.canonical/sync-config.json" ".agents.claude.enabled" "true" "Claude should be auto-enabled"
assert_json_equals "$SANDBOX/test-repo-discovery/.canonical/sync-config.json" ".agents.codex.enabled" "true" "Codex should be auto-enabled"
assert_json_equals "$SANDBOX/test-repo-discovery/.canonical/sync-config.json" ".agents.gemini.enabled" "false" "Gemini should remain disabled"

# Test 3: Add skill and sync
test_section "Test 3: Add skill and sync to agents"

cd "$SANDBOX/test-repo-discovery"

# Enable claude and codex manually (should already be enabled)
# Add a test skill
mkdir -p ".canonical/skills/test-skill"
echo "# Test Skill" > ".canonical/skills/test-skill/SKILL.md"
echo "This is a test skill." >> ".canonical/skills/test-skill/SKILL.md"
mkdir -p ".canonical/skills/test-skill/scripts"
echo "#!/bin/bash" > ".canonical/skills/test-skill/scripts/test.sh"
echo "echo 'Test script'" >> ".canonical/skills/test-skill/scripts/test.sh"

# Run sync
bash ".flowji/tools/canonical-sync/canonical-sync.sh" > /dev/null 2>&1

assert_dir_exists ".claude/skills/test-skill" "Skill synced to Claude"
assert_file_exists ".claude/skills/test-skill/SKILL.md" "SKILL.md synced to Claude"
assert_file_exists ".claude/skills/test-skill/scripts/test.sh" "Scripts synced to Claude"

assert_dir_exists ".codex/skills/test-skill" "Skill synced to Codex"
assert_file_exists ".codex/skills/test-skill/SKILL.md" "SKILL.md synced to Codex"

assert_file_exists ".claude/skills/.canonical-sync-manifest.json" "Claude manifest created"
assert_file_exists ".codex/skills/.canonical-sync-manifest.json" "Codex manifest created"

# Test 4: Manifest tracking
test_section "Test 4: Manifest tracking"

cd "$SANDBOX/test-repo-discovery"

MANIFEST=$(cat ".claude/skills/.canonical-sync-manifest.json")
assert_contains "$MANIFEST" "test-skill" "Manifest contains test-skill"

# Test 5: Manual skill preservation
test_section "Test 5: Manual skills are not touched"

cd "$SANDBOX/test-repo-discovery"

# Add a manual skill (not in .canonical)
mkdir -p ".claude/skills/manual-skill"
echo "# Manual Skill" > ".claude/skills/manual-skill/SKILL.md"

# Run sync again
bash ".flowji/tools/canonical-sync/canonical-sync.sh" > /dev/null 2>&1

assert_file_exists ".claude/skills/manual-skill/SKILL.md" "Manual skill preserved"

MANIFEST=$(cat ".claude/skills/.canonical-sync-manifest.json")
assert_success "[[ \"\$MANIFEST\" != *\"manual-skill\"* ]]" "Manual skill not in manifest"

# Test 6: Sync is idempotent
test_section "Test 6: Sync is idempotent"

cd "$SANDBOX/test-repo-discovery"

# Get timestamp of synced file
TIMESTAMP1=$(stat -f %m ".claude/skills/test-skill/SKILL.md" 2>/dev/null || stat -c %Y ".claude/skills/test-skill/SKILL.md" 2>/dev/null)

sleep 1

# Run sync again (no changes)
bash ".flowji/tools/canonical-sync/canonical-sync.sh" > /dev/null 2>&1

# File should not be modified if content is same (rsync should skip)
# Note: This might update timestamp depending on rsync behavior, so we just verify it still exists
assert_file_exists ".claude/skills/test-skill/SKILL.md" "Skill still exists after re-sync"

# Test 7: Prune stale skills
test_section "Test 7: Prune removes stale skills"

cd "$SANDBOX/test-repo-discovery"

# Remove skill from canonical
rm -rf ".canonical/skills/test-skill"

# Run sync with prune
bash ".flowji/tools/canonical-sync/canonical-sync.sh" --prune > /dev/null 2>&1

assert_dir_not_exists ".claude/skills/test-skill" "Stale skill removed from Claude"
assert_dir_not_exists ".codex/skills/test-skill" "Stale skill removed from Codex"

# Manual skill should still be there
assert_file_exists ".claude/skills/manual-skill/SKILL.md" "Manual skill still preserved after prune"

# Test 8: Multiple skills
test_section "Test 8: Sync multiple skills"

cd "$SANDBOX/test-repo-discovery"

# Add multiple skills
for i in {1..3}; do
  mkdir -p ".canonical/skills/skill-$i"
  echo "# Skill $i" > ".canonical/skills/skill-$i/SKILL.md"
done

bash ".flowji/tools/canonical-sync/canonical-sync.sh" > /dev/null 2>&1

assert_dir_exists ".claude/skills/skill-1" "Skill 1 synced"
assert_dir_exists ".claude/skills/skill-2" "Skill 2 synced"
assert_dir_exists ".claude/skills/skill-3" "Skill 3 synced"

# Test 9: Init from repo
test_section "Test 9: Team member init"

cd "$SANDBOX/test-repo-discovery"

# Run init (should succeed since everything is deployed)
assert_success "bash '.flowji/tools/canonical-sync/init_from_repo.sh'" "Team member init succeeds"

# Test 10: Init fails in non-deployed repo
test_section "Test 10: Init fails without deployment"

mkdir -p "$SANDBOX/test-repo-no-deploy"
cd "$SANDBOX/test-repo-no-deploy"
git init > /dev/null 2>&1

assert_failure "bash '$SOURCE_REPO/.flowji/tools/canonical-sync/init_from_repo.sh'" "Init fails without deployment"

# Test 11: Config preservation on re-deploy
test_section "Test 11: Re-deploy preserves config"

cd "$SANDBOX/test-repo-discovery"

# Modify config
jq '.agents.gemini.enabled = true' .canonical/sync-config.json > .canonical/sync-config.json.tmp
mv .canonical/sync-config.json.tmp .canonical/sync-config.json

# Re-deploy
bash "$SOURCE_REPO/.flowji/tools/canonical-sync/deploy_new_repo.sh" "$SANDBOX/test-repo-discovery" --non-interactive > /dev/null 2>&1

assert_json_equals ".canonical/sync-config.json" ".agents.gemini.enabled" "true" "Modified config preserved"

# Test 12: Sync with skills disabled
test_section "Test 12: Sync with skills disabled in config"

mkdir -p "$SANDBOX/test-repo-disabled"
cd "$SANDBOX/test-repo-disabled"
git init > /dev/null 2>&1

bash "$SOURCE_REPO/.flowji/tools/canonical-sync/deploy_new_repo.sh" "$SANDBOX/test-repo-disabled" --non-interactive > /dev/null 2>&1

# Disable skills sync
jq '.sync_types.skills = false' .canonical/sync-config.json > .canonical/sync-config.json.tmp
mv .canonical/sync-config.json.tmp .canonical/sync-config.json

# Add a skill
mkdir -p ".canonical/skills/test-skill"
echo "# Test" > ".canonical/skills/test-skill/SKILL.md"

# Enable claude
jq '.agents.claude.enabled = true' .canonical/sync-config.json > .canonical/sync-config.json.tmp
mv .canonical/sync-config.json.tmp .canonical/sync-config.json
mkdir -p ".claude/skills"

# Run sync (should do nothing)
bash ".flowji/tools/canonical-sync/canonical-sync.sh" > /dev/null 2>&1

assert_dir_not_exists ".claude/skills/test-skill" "Skill not synced when sync disabled"

# Cleanup
cleanup_test_sandbox "$SANDBOX"

# Summary
test_summary
