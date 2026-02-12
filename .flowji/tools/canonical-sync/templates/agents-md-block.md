<!-- canonical-sync:start -->
## Canonical Sync

This project uses **Canonical Sync** to maintain a single source of truth for AI agent skills.

### How it works

- **Source of truth:** `.canonical/skills/` contains all project skills
- **Sync mechanism:** Skills are copied (not symlinked) to each agent's directory
- **Currently enabled agents:** {{ENABLED_AGENTS}}

### Adding a new skill

1. Create a folder in `.canonical/skills/<skill-name>/`
2. Add at minimum a `SKILL.md` file (optionally include `scripts/`, `references/`, `assets/`)
3. Run the sync: `bash .flowji/tools/canonical-sync/canonical-sync.sh`

### Safety

Manually-added skills in agent directories are safe. Canonical Sync tracks its own via `.canonical-sync-manifest.json` and will not touch skills it didn't create.

### Configuration

Edit `.canonical/sync-config.json` to enable/disable agents or modify sync behavior.
<!-- canonical-sync:end -->
