#!/usr/bin/env bash
#
# Install global /canonical-sync command for AI agents
#
# This installs a global command that can be invoked from any project
# to deploy or sync canonical-sync.
#
# Usage:
#   ./install_global_command.sh
#

set -e

# Get script directory (source repo)
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
SOURCE_REPO="$( cd "$SCRIPT_DIR/../../.." && pwd )"

echo "Installing global /canonical-sync command"
echo ""
echo "This will install commands for:"
echo "  • Claude Code (~/.claude/commands/)"
echo "  • OpenCode (~/.config/opencode/command/)"
echo "  • Codex (~/.codex/prompts/)"
echo ""

# Prompt for source repo path (default to current)
echo "Source repository location:"
echo "  $SOURCE_REPO"
echo ""
read -p "Is this correct? (Y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Nn]$ ]]; then
  read -p "Enter the full path to canonical-sync source repo: " SOURCE_REPO
  if [[ ! -d "$SOURCE_REPO/.flowji/tools/canonical-sync" ]]; then
    echo "ERROR: Invalid source repo. Must contain .flowji/tools/canonical-sync/"
    exit 1
  fi
fi

TEMPLATE="$SOURCE_REPO/.flowji/tools/canonical-sync/templates/canonical-sync-command.md"

if [[ ! -f "$TEMPLATE" ]]; then
  echo "ERROR: Template not found: $TEMPLATE"
  exit 1
fi

# Replace placeholder with actual path
COMMAND_CONTENT=$(sed "s|{{CANONICAL_SYNC_HOME}}|$SOURCE_REPO|g" "$TEMPLATE")

# Install for Claude Code
CLAUDE_CMD_DIR="$HOME/.claude/commands"
if [[ -d "$HOME/.claude" ]]; then
  mkdir -p "$CLAUDE_CMD_DIR"
  echo "$COMMAND_CONTENT" > "$CLAUDE_CMD_DIR/canonical-sync.md"
  echo "✓ Installed for Claude Code: $CLAUDE_CMD_DIR/canonical-sync.md"
else
  echo "⊘ Claude Code directory not found, skipping"
fi

# Install for OpenCode
OPENCODE_CMD_DIR="$HOME/.config/opencode/command"
if [[ -d "$HOME/.config/opencode" ]]; then
  mkdir -p "$OPENCODE_CMD_DIR"
  echo "$COMMAND_CONTENT" > "$OPENCODE_CMD_DIR/canonical-sync.md"
  echo "✓ Installed for OpenCode: $OPENCODE_CMD_DIR/canonical-sync.md"
else
  echo "⊘ OpenCode directory not found, skipping"
fi

# Install for Codex
CODEX_CMD_DIR="$HOME/.codex/prompts"
if [[ -d "$HOME/.codex" ]]; then
  mkdir -p "$CODEX_CMD_DIR"
  echo "$COMMAND_CONTENT" > "$CODEX_CMD_DIR/canonical-sync.md"
  echo "✓ Installed for Codex: $CODEX_CMD_DIR/canonical-sync.md"
else
  echo "⊘ Codex directory not found, skipping"
fi

echo ""
echo "═══════════════════════════════════════════════════════════"
echo "✓ Installation complete!"
echo "═══════════════════════════════════════════════════════════"
echo ""
echo "You can now use /canonical-sync from within any project in your AI agent."
echo ""
echo "The command will:"
echo "  • Deploy canonical-sync if not already deployed"
echo "  • Sync skills if already deployed"
echo ""

exit 0
