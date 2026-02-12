#!/usr/bin/env bash
#
# Deploy Canonical Sync to a target repository
#
# Usage:
#   ./deploy_new_repo.sh /path/to/target/repo
#

set -e

# Get script directory (source repo)
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
SOURCE_REPO="$( cd "$SCRIPT_DIR/../../.." && pwd )"

# Parse arguments
NON_INTERACTIVE=false
TARGET_REPO=""

for arg in "$@"; do
  case $arg in
    --non-interactive)
      NON_INTERACTIVE=true
      ;;
    *)
      if [[ -z "$TARGET_REPO" ]]; then
        TARGET_REPO="$arg"
      fi
      ;;
  esac
done

if [[ -z "$TARGET_REPO" ]]; then
  echo "Usage: $0 /path/to/target/repo [--non-interactive]"
  exit 1
fi

# Validate target repo
if [[ ! -d "$TARGET_REPO" ]]; then
  echo "ERROR: Target directory does not exist: $TARGET_REPO"
  exit 1
fi

# Check if target is a git repo (optional but recommended)
if [[ ! -d "$TARGET_REPO/.git" ]]; then
  if [[ "$NON_INTERACTIVE" == false ]]; then
    echo "WARNING: $TARGET_REPO is not a git repository"
    read -p "Continue anyway? (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
      exit 1
    fi
  else
    echo "WARNING: $TARGET_REPO is not a git repository (continuing in non-interactive mode)"
  fi
fi

echo "Deploying Canonical Sync to: $TARGET_REPO"
echo ""

# Check for jq
if ! command -v jq &> /dev/null; then
  echo "ERROR: jq is required but not installed."
  echo "Install it with: brew install jq"
  exit 1
fi

# Step 1: Copy tool to target repo
echo "1. Copying canonical-sync tool..."
TARGET_TOOL_DIR="$TARGET_REPO/.flowji/tools/canonical-sync"
mkdir -p "$TARGET_TOOL_DIR"

# Copy all tool files (use rsync or cp)
if command -v rsync &> /dev/null; then
  rsync -a --exclude='.git' "$SCRIPT_DIR/" "$TARGET_TOOL_DIR/"
else
  cp -r "$SCRIPT_DIR/"* "$TARGET_TOOL_DIR/"
  # Remove .git if it exists
  rm -rf "$TARGET_TOOL_DIR/.git"
fi
echo "   ✓ Tool files copied to .flowji/tools/canonical-sync/"

# Step 2: Create .canonical/skills/ directory and copy canonical-sync skill
echo ""
echo "2. Setting up .canonical/skills/ directory..."
mkdir -p "$TARGET_REPO/.canonical/skills"
touch "$TARGET_REPO/.canonical/skills/.gitkeep"

# Copy the canonical-sync skill if it exists in source repo
CANONICAL_SYNC_SKILL="$SOURCE_REPO/.canonical/skills/canonical-sync"
if [[ -d "$CANONICAL_SYNC_SKILL" ]]; then
  mkdir -p "$TARGET_REPO/.canonical/skills/canonical-sync"
  if command -v rsync &> /dev/null; then
    rsync -a "$CANONICAL_SYNC_SKILL/" "$TARGET_REPO/.canonical/skills/canonical-sync/"
  else
    cp -r "$CANONICAL_SYNC_SKILL/"* "$TARGET_REPO/.canonical/skills/canonical-sync/"
  fi
  echo "   ✓ Created .canonical/skills/"
  echo "   ✓ Copied canonical-sync skill (self-documenting)"
else
  echo "   ✓ Created .canonical/skills/"
  echo "   ⚠ canonical-sync skill not found in source repo"
fi

# Step 3: Auto-discover agents
echo ""
echo "3. Auto-discovering agents..."
DISCOVERED_AGENTS=()

# Map agent names to directories (Bash 3.2 compatible — no associative arrays)
agent_dir_for() {
  case "$1" in
    claude)   echo ".claude" ;;
    codex)    echo ".codex" ;;
    opencode) echo ".opencode" ;;
    gemini)   echo ".gemini" ;;
    copilot)  echo ".github" ;;
    qwen)     echo ".qwen" ;;
  esac
}

AGENT_NAMES=(claude codex opencode gemini copilot qwen)
for agent in "${AGENT_NAMES[@]}"; do
  dir=$(agent_dir_for "$agent")
  if [[ -d "$TARGET_REPO/$dir" ]]; then
    DISCOVERED_AGENTS+=("$agent")
    echo "   ✓ Found: $agent ($dir)"
  fi
done

if [[ ${#DISCOVERED_AGENTS[@]} -eq 0 ]]; then
  echo "   No existing agent directories found. All agents will be disabled by default."
fi

# Step 4: Create sync-config.json
echo ""
echo "4. Creating sync configuration..."
CONFIG_FILE="$TARGET_REPO/.canonical/sync-config.json"

if [[ -f "$CONFIG_FILE" ]]; then
  echo "   ℹ sync-config.json already exists. Skipping config creation."
else
  # Read default config
  DEFAULT_CONFIG="$TARGET_TOOL_DIR/config/default-agents.json"

  # Create config with discovered agents enabled
  CONFIG_JSON=$(jq '.' "$DEFAULT_CONFIG")

  for agent in "${DISCOVERED_AGENTS[@]}"; do
    CONFIG_JSON=$(echo "$CONFIG_JSON" | jq ".agents.$agent.enabled = true")
  done

  echo "$CONFIG_JSON" > "$CONFIG_FILE"
  echo "   ✓ Created .canonical/sync-config.json"

  if [[ ${#DISCOVERED_AGENTS[@]} -gt 0 ]]; then
    echo "   ✓ Enabled agents: ${DISCOVERED_AGENTS[*]}"
  fi
fi

# Step 5: Update AGENTS.md
echo ""
echo "5. Updating AGENTS.md..."
AGENTS_MD="$TARGET_REPO/AGENTS.md"
TEMPLATE="$TARGET_TOOL_DIR/templates/agents-md-block.md"

# Read enabled agents from config
if [[ -f "$CONFIG_FILE" ]]; then
  ENABLED_LIST=$(jq -r '.agents | to_entries[] | select(.value.enabled == true) | .key' "$CONFIG_FILE" | tr '\n' ', ' | sed 's/,$//')
  if [[ -z "$ENABLED_LIST" ]]; then
    ENABLED_LIST="none"
  fi
else
  ENABLED_LIST="none"
fi

# Replace placeholder in template (escape special chars for sed)
ENABLED_LIST_ESCAPED=$(echo "$ENABLED_LIST" | sed 's/[&/\]/\\&/g')
MANAGED_BLOCK=$(sed "s/{{ENABLED_AGENTS}}/$ENABLED_LIST_ESCAPED/g" "$TEMPLATE")

# Update or create AGENTS.md
if [[ -f "$AGENTS_MD" ]]; then
  # Check if managed block exists
  if grep -q "<!-- canonical-sync:start -->" "$AGENTS_MD"; then
    # Replace existing block (write new block to temp file for awk to read)
    BLOCK_TMP=$(mktemp)
    echo "$MANAGED_BLOCK" > "$BLOCK_TMP"
    awk -v blockfile="$BLOCK_TMP" '
      /<!-- canonical-sync:start -->/ {
        while ((getline line < blockfile) > 0) print line
        close(blockfile)
        skip=1
        next
      }
      /<!-- canonical-sync:end -->/ {
        skip=0
        next
      }
      !skip
    ' "$AGENTS_MD" > "$AGENTS_MD.tmp"
    rm -f "$BLOCK_TMP"
    mv "$AGENTS_MD.tmp" "$AGENTS_MD"
    echo "   ✓ Updated existing managed block in AGENTS.md"
  else
    # Append block
    echo "" >> "$AGENTS_MD"
    echo "$MANAGED_BLOCK" >> "$AGENTS_MD"
    echo "   ✓ Added managed block to AGENTS.md"
  fi
else
  # Create new file
  echo "$MANAGED_BLOCK" > "$AGENTS_MD"
  echo "   ✓ Created AGENTS.md with managed block"
fi

# Step 6: Update .gitignore
echo ""
echo "6. Updating .gitignore..."
GITIGNORE="$TARGET_REPO/.gitignore"
GITIGNORE_TEMPLATE="$TARGET_TOOL_DIR/templates/gitignore-block.txt"

if [[ -f "$GITIGNORE" ]]; then
  if ! grep -q "# canonical-sync:start" "$GITIGNORE"; then
    echo "" >> "$GITIGNORE"
    cat "$GITIGNORE_TEMPLATE" >> "$GITIGNORE"
    echo "   ✓ Added canonical-sync block to .gitignore"
  else
    echo "   ℹ .gitignore already contains canonical-sync block"
  fi
else
  cat "$GITIGNORE_TEMPLATE" > "$GITIGNORE"
  echo "   ✓ Created .gitignore with canonical-sync block"
fi

# Summary
echo ""
echo "═══════════════════════════════════════════════════════════"
echo "✓ Deployment complete!"
echo "═══════════════════════════════════════════════════════════"
echo ""
echo "Auto-detected agents: ${#DISCOVERED_AGENTS[@]}"
if [[ ${#DISCOVERED_AGENTS[@]} -gt 0 ]]; then
  for agent in "${DISCOVERED_AGENTS[@]}"; do
    echo "  • $agent"
  done
fi
echo ""
echo "Next steps:"
echo "  1. cd $TARGET_REPO"
echo "  2. Add skills to .canonical/skills/<skill-name>/"
echo "  3. Run: bash .flowji/tools/canonical-sync/canonical-sync.sh"
echo ""
echo "Or use the global /canonical-sync command from within your AI agent"
echo "(requires install_global_command.sh to be run first)"
echo ""

exit 0
