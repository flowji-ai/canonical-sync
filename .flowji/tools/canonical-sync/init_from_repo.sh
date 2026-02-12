#!/usr/bin/env bash
#
# Initialize canonical-sync for team members who cloned a repo
#
# This script is for team members who clone a repo that already has
# canonical-sync deployed. It runs pre-flight checks and syncs skills.
#
# Usage:
#   cd /path/to/project
#   bash .flowji/tools/canonical-sync/init_from_repo.sh
#

set -e

echo "Canonical Sync — Team Member Init"
echo ""

# Step 1: Verify tool is deployed
echo "1. Checking if canonical-sync is deployed..."
if [[ ! -d ".flowji/tools/canonical-sync" ]]; then
  echo "   ERROR: canonical-sync not deployed in this repo."
  echo "   Ask the repo owner to run deploy_new_repo.sh"
  exit 1
fi
echo "   ✓ Tool found"

# Step 2: Verify .canonical/skills/ exists
echo ""
echo "2. Checking .canonical/skills/ directory..."
if [[ ! -d ".canonical/skills" ]]; then
  echo "   ERROR: .canonical/skills/ does not exist."
  echo "   This repo may not be properly set up."
  exit 1
fi
echo "   ✓ Skills directory found"

# Step 3: Verify config exists
echo ""
echo "3. Checking sync configuration..."
if [[ ! -f ".canonical/sync-config.json" ]]; then
  echo "   ERROR: .canonical/sync-config.json not found."
  echo "   This repo may not be properly configured."
  exit 1
fi
echo "   ✓ Config found"

# Step 4: Run sync
echo ""
echo "4. Running sync..."
bash .flowji/tools/canonical-sync/canonical-sync.sh "$@"

echo ""
echo "═══════════════════════════════════════════════════════════"
echo "✓ Init complete!"
echo "═══════════════════════════════════════════════════════════"
echo ""
echo "To sync in the future, run:"
echo "  bash .flowji/tools/canonical-sync/canonical-sync.sh"
echo ""

exit 0
