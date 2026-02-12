#!/usr/bin/env bash
#
# Canonical Sync — Core sync script
# Syncs skills from .canonical/skills/ to enabled agent directories
#
# Agent Compatibility Notes:
# - Claude Code: Symlinks partially broken (issue #14836). Copies work perfectly.
# - Codex CLI: Symlinks confirmed working (issue #8369 closed). Copies also work.
# - OpenCode: Symlinks confirmed working (followSymlinks: true). Copies also work.
# - Gemini CLI: Raw symlinks broken. Has 'gemini skills link' command (v0.27.0+). Copies work.
# - GitHub Copilot: Symlink behaviour undocumented. Copies work.
# - Qwen: Undocumented. Copies assumed to work.
#
# Usage:
#   ./canonical-sync.sh [--prune] [--verbose]
#
# Options:
#   --prune    Remove skills from agent directories that no longer exist in .canonical/skills/
#   --verbose  Show detailed output for every operation
#

set -e
set -o pipefail  # Catch errors in pipes

# Configuration
CANONICAL_DIR=".canonical/skills"
CONFIG_FILE=".canonical/sync-config.json"
MANIFEST_FILE=".canonical-sync-manifest.json"

# Flags
PRUNE=false
VERBOSE=false

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --prune)
      PRUNE=true
      shift
      ;;
    --verbose)
      VERBOSE=true
      shift
      ;;
    *)
      echo "Unknown option: $1"
      echo "Usage: $0 [--prune] [--verbose]"
      exit 1
      ;;
  esac
done

# Helper functions
log_verbose() {
  if [[ "$VERBOSE" == true ]]; then
    echo "$@"
  fi
}

log_info() {
  echo "$@"
}

log_error() {
  echo "ERROR: $@" >&2
}

# Check for jq
if ! command -v jq &> /dev/null; then
  log_error "jq is required but not installed."
  log_error "Install it with: brew install jq"
  exit 1
fi

# Check for rsync and set sync method
SYNC_METHOD="cp"
if command -v rsync &> /dev/null; then
  SYNC_METHOD="rsync"
  log_verbose "Using rsync for file synchronization"
else
  log_verbose "rsync not found, using cp as fallback"
fi

# Check for config file
if [[ ! -f "$CONFIG_FILE" ]]; then
  log_error "No sync-config.json found."
  log_error "Run deploy_new_repo.sh or create .canonical/sync-config.json"
  exit 1
fi

# Validate config is valid JSON
if ! jq empty "$CONFIG_FILE" 2>/dev/null; then
  log_error "Invalid JSON in $CONFIG_FILE"
  exit 1
fi

# Read config
log_verbose "Reading configuration from $CONFIG_FILE"
SKILLS_SYNC_ENABLED=$(jq -r '.sync_types.skills // false' "$CONFIG_FILE")

if [[ "$SKILLS_SYNC_ENABLED" != "true" ]]; then
  log_info "Skills sync is disabled in config. Nothing to do."
  exit 0
fi

# Check if canonical skills directory exists
if [[ ! -d "$CANONICAL_DIR" ]]; then
  log_error "$CANONICAL_DIR does not exist."
  log_error "Create it with: mkdir -p $CANONICAL_DIR"
  exit 1
fi

# Get list of skills in canonical directory
SKILLS=()
if [[ -d "$CANONICAL_DIR" ]]; then
  while IFS= read -r skill_dir; do
    skill_name=$(basename "$skill_dir")
    # Skip .gitkeep and hidden files
    if [[ "$skill_name" != ".gitkeep" && "$skill_name" != .* ]]; then
      # Verify it's a directory with at least SKILL.md
      if [[ -d "$skill_dir" && -f "$skill_dir/SKILL.md" ]]; then
        SKILLS+=("$skill_name")
        log_verbose "Found skill: $skill_name"
      else
        log_verbose "Skipping $skill_name (not a valid skill directory)"
      fi
    fi
  done < <(find "$CANONICAL_DIR" -mindepth 1 -maxdepth 1 -type d)
fi

if [[ ${#SKILLS[@]} -eq 0 ]]; then
  log_info "No skills found in $CANONICAL_DIR"
fi

# Get enabled agents
ENABLED_AGENTS=$(jq -r '.agents | to_entries[] | select(.value.enabled == true) | .key' "$CONFIG_FILE")

if [[ -z "$ENABLED_AGENTS" ]]; then
  log_info "No agents enabled in config. Nothing to sync."
  exit 0
fi

# Sync counter
TOTAL_SYNCED=0
TOTAL_REMOVED=0

# Sync skills to each enabled agent
for agent in $ENABLED_AGENTS; do
  log_verbose ""
  log_verbose "Processing agent: $agent"

  # Get agent's skills directory
  AGENT_SKILLS_DIR=$(jq -r ".agents.$agent.skills_dir // empty" "$CONFIG_FILE")

  if [[ -z "$AGENT_SKILLS_DIR" ]]; then
    log_error "No skills_dir configured for agent: $agent"
    continue
  fi

  log_verbose "  Target directory: $AGENT_SKILLS_DIR"

  # Create agent skills directory if it doesn't exist
  mkdir -p "$AGENT_SKILLS_DIR"

  # Read or create manifest
  MANIFEST_PATH="$AGENT_SKILLS_DIR/$MANIFEST_FILE"
  if [[ -f "$MANIFEST_PATH" ]]; then
    MANAGED_SKILLS=$(jq -r '.skills[]? // empty' "$MANIFEST_PATH")
  else
    MANAGED_SKILLS=""
  fi

  # Sync each skill
  SYNCED_THIS_AGENT=0
  NEW_MANAGED_SKILLS=()

  for skill in "${SKILLS[@]}"; do
    SRC="$CANONICAL_DIR/$skill"
    DEST="$AGENT_SKILLS_DIR/$skill"

    # Sync using rsync or cp
    SYNC_SUCCESS=false
    if [[ "$SYNC_METHOD" == "rsync" ]]; then
      # Use rsync to copy only changed files
      if rsync -a --delete "$SRC/" "$DEST/" > /dev/null 2>&1; then
        SYNC_SUCCESS=true
      fi
    else
      # Use cp as fallback
      # Remove dest if it exists to ensure clean copy
      if [[ -d "$DEST" ]]; then
        rm -rf "$DEST"
      fi
      if cp -r "$SRC" "$DEST" > /dev/null 2>&1; then
        SYNC_SUCCESS=true
      fi
    fi

    if [[ "$SYNC_SUCCESS" == true ]]; then
      log_verbose "  ✓ Synced: $skill"
      SYNCED_THIS_AGENT=$((SYNCED_THIS_AGENT + 1))
      NEW_MANAGED_SKILLS+=("$skill")
    else
      log_error "Failed to sync $skill to $AGENT_SKILLS_DIR"
    fi
  done

  TOTAL_SYNCED=$((TOTAL_SYNCED + SYNCED_THIS_AGENT))

  # Handle pruning if enabled
  if [[ "$PRUNE" == true ]]; then
    log_verbose "  Checking for stale skills to remove..."
    # Use while loop to handle skill names with spaces
    while IFS= read -r managed_skill; do
      [[ -z "$managed_skill" ]] && continue
      # Check if this skill still exists in canonical
      if [[ ! -d "$CANONICAL_DIR/$managed_skill" ]]; then
        SKILL_PATH="$AGENT_SKILLS_DIR/$managed_skill"
        if [[ -d "$SKILL_PATH" ]]; then
          log_verbose "  ✗ Removing stale skill: $managed_skill"
          rm -rf "$SKILL_PATH"
          TOTAL_REMOVED=$((TOTAL_REMOVED + 1))
        fi
      fi
    done <<< "$MANAGED_SKILLS"
  fi

  # Update manifest
  if [[ ${#NEW_MANAGED_SKILLS[@]} -eq 0 ]]; then
    SKILLS_JSON="[]"
  else
    SKILLS_JSON=$(printf '%s\n' "${NEW_MANAGED_SKILLS[@]}" | jq -R . | jq -s .)
  fi

  MANIFEST_JSON=$(jq -n \
    --arg version "1.0" \
    --arg updated "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    --argjson skills "$SKILLS_JSON" \
    '{version: $version, last_sync: $updated, skills: $skills}')

  echo "$MANIFEST_JSON" > "${MANIFEST_PATH}.tmp"
  mv "${MANIFEST_PATH}.tmp" "$MANIFEST_PATH"
  log_verbose "  Updated manifest: $MANIFEST_PATH"
done

# Summary
log_info ""
if [[ ${#SKILLS[@]} -eq 0 ]]; then
  log_info "✓ No skills to sync"
else
  AGENT_COUNT=$(echo "$ENABLED_AGENTS" | wc -w | tr -d ' ')
  log_info "✓ Synced ${#SKILLS[@]} skill(s) to $AGENT_COUNT agent(s)"
fi

if [[ "$PRUNE" == true && $TOTAL_REMOVED -gt 0 ]]; then
  log_info "✓ Removed $TOTAL_REMOVED stale skill(s)"
fi

# Check if any syncs failed
TOTAL_EXPECTED=$((${#SKILLS[@]} * $(echo "$ENABLED_AGENTS" | wc -w | tr -d ' ')))
if [[ $TOTAL_SYNCED -lt $TOTAL_EXPECTED ]]; then
  log_error "Some skills failed to sync ($TOTAL_SYNCED/$TOTAL_EXPECTED)"
  exit 1
fi

exit 0
