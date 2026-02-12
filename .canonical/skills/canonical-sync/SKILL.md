# Canonical Sync

Manage skills from a single source of truth (`.canonical/skills/`) and sync to all enabled agent directories.

## What it does

Canonical Sync maintains consistency across AI agent skill directories:
- **Single source:** All skills live in `.canonical/skills/`
- **Auto-sync:** Copies skills to enabled agents (`.claude/`, `.codex/`, etc.)
- **Safe:** Preserves manually-added skills (tracks synced skills via manifest)
- **Efficient:** Uses rsync when available, falls back to cp

## Usage

### Sync skills to agents

```bash
bash .flowji/tools/canonical-sync/canonical-sync.sh
```

### Sync with verbose output

```bash
bash .flowji/tools/canonical-sync/canonical-sync.sh --verbose
```

### Remove stale skills (caution)

```bash
bash .flowji/tools/canonical-sync/canonical-sync.sh --prune
```

The `--prune` flag removes skills from agent directories that no longer exist in `.canonical/skills/`. Only synced skills are removed (manually-added skills are safe).

## Adding a new skill

1. Create skill directory:
   ```bash
   mkdir -p .canonical/skills/my-new-skill
   ```

2. Add SKILL.md (required):
   ```bash
   cat > .canonical/skills/my-new-skill/SKILL.md << 'EOF'
   # My New Skill

   Description of what this skill does.

   ## Usage

   How to use this skill.
   EOF
   ```

3. Optionally add subdirectories:
   - `scripts/` - Executable scripts
   - `references/` - Documentation
   - `assets/` - Images, templates

4. Run sync:
   ```bash
   bash .flowji/tools/canonical-sync/canonical-sync.sh
   ```

## Configuration

Edit `.canonical/sync-config.json` to enable/disable agents:

```json
{
  "version": "1.0",
  "sync_types": {
    "skills": true
  },
  "agents": {
    "claude": { "enabled": true, "skills_dir": ".claude/skills" },
    "codex": { "enabled": false, "skills_dir": ".codex/skills" }
  }
}
```

## How syncing works

1. Script reads config to find enabled agents
2. For each skill in `.canonical/skills/`:
   - Validates SKILL.md exists
   - Copies entire skill directory to each agent's skills folder
3. Updates `.canonical-sync-manifest.json` in each agent directory
4. Manifest tracks which skills were synced (prevents accidental deletion)

## Manifest safety system

Each agent directory gets `.canonical-sync-manifest.json`:

```json
{
  "version": "1.0",
  "last_sync": "2026-02-12T07:30:00Z",
  "skills": ["skill-1", "skill-2", "canonical-sync"]
}
```

- **Only synced skills** are tracked in manifest
- **Manually-added skills** are NOT in manifest, so they're preserved
- `--prune` only removes skills in the manifest that no longer exist in `.canonical/skills/`

## Troubleshooting

### "No skills found"
Check that `.canonical/skills/` contains directories with `SKILL.md` files.

### "No agents enabled"
Enable at least one agent in `.canonical/sync-config.json`.

### "jq is required"
Install jq: `brew install jq` (macOS) or `apt-get install jq` (Linux)

### Skills not syncing
1. Run with `--verbose` to see detailed output
2. Check file permissions on `.canonical/skills/`
3. Verify agent directories exist (e.g., `.claude/`)

### Manual skill got overwritten
This shouldn't happen! Check if the skill name matches one in `.canonical/skills/`. Canonical Sync only manages skills it synced.

## Team member workflow

After cloning this repo:

```bash
bash .flowji/tools/canonical-sync/init_from_repo.sh
```

This validates deployment and runs initial sync.

## Files created by canonical-sync

- `.canonical/sync-config.json` - Configuration
- `.canonical/skills/.gitkeep` - Empty placeholder
- `.flowji/tools/canonical-sync/` - Tool scripts
- `.claude/skills/.canonical-sync-manifest.json` - Sync tracking
- `AGENTS.md` - This documentation (managed block)
- `.gitignore` - Managed block (currently empty)

## Version

This project uses Canonical Sync v0.1.0.

For more information, see the [Canonical Sync source repository](https://github.com/flowji-ai/canonical-sync).
