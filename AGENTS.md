# AI Agent Skills

This repository uses **Canonical Sync** to maintain agent skills.

## Quick Reference

**Source of truth:** `.canonical/skills/`
**Sync command:** `bash .flowji/tools/canonical-sync/canonical-sync.sh`

### Adding a skill

1. Create folder: `.canonical/skills/<skill-name>/`
2. Add `SKILL.md` file (required)
3. Run: `bash .flowji/tools/canonical-sync/canonical-sync.sh`

### Configuration

Edit `.canonical/sync-config.json` to enable/disable agents.

### Safety

Manually-added skills in agent directories are preserved. Canonical Sync only manages skills it synced (tracked in `.canonical-sync-manifest.json`).

See `.canonical/skills/canonical-sync/SKILL.md` for detailed usage.
