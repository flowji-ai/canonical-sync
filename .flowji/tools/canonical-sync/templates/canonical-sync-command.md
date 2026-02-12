# Canonical Sync Command

You are being asked to run the Canonical Sync tool, which maintains a single source of truth for AI agent skills.

## What to do

1. **Check if canonical-sync is deployed in the current project:**
   - Look for `.flowji/tools/canonical-sync/` directory

2. **If NOT deployed:**
   - Copy the canonical-sync tool from `{{CANONICAL_SYNC_HOME}}/.flowji/tools/canonical-sync/` to the current project's `.flowji/tools/canonical-sync/`
   - Create `.canonical/skills/` directory if it doesn't exist (with `.gitkeep`)
   - Auto-discover existing agent directories (`.claude/`, `.codex/`, `.opencode/`, `.gemini/`, `.github/`, `.qwen/`)
   - Create `.canonical/sync-config.json` based on the default config, enabling discovered agents
   - Update AGENTS.md with the canonical-sync managed block
   - Add .gitignore entries if needed
   - Report what agents were auto-detected and that deployment is complete

3. **If already deployed:**
   - Run `bash .flowji/tools/canonical-sync/canonical-sync.sh` to sync skills from `.canonical/skills/` to each enabled agent's skills directory
   - Report what was synced or confirm everything is up to date

## Important Notes

- The source repo location is embedded in this template as: `{{CANONICAL_SYNC_HOME}}`
- Skills are copied (not symlinked) for maximum agent compatibility
- Each repo is self-contained once deployed
- Only enabled agents in `.canonical/sync-config.json` are targeted
