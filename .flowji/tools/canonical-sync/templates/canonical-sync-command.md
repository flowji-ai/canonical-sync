# Canonical Sync

Sync AI agent skills from `.canonical/skills/` to all enabled agent directories.

## User Input

```
$ARGUMENTS
```

Arguments are optional. Supported flags: `--prune` (remove stale skills), `--verbose` (detailed output).

## Execution

1. **Check deployment status:**
   - If `.flowji/tools/canonical-sync/` exists in the current project, go to step 3
   - If it does NOT exist, go to step 2

2. **Deploy (first time only):**
   Run the deploy script from the source repo:
   ```bash
   bash "{{CANONICAL_SYNC_HOME}}/.flowji/tools/canonical-sync/deploy_new_repo.sh" "$(pwd)"
   ```
   - ERROR: If the script exits non-zero, report the error and stop
   - After deployment, continue to step 3

3. **Sync skills:**
   Run the sync script from the current project:
   ```bash
   bash .flowji/tools/canonical-sync/canonical-sync.sh $ARGUMENTS
   ```
   - Pass through any user arguments (`--prune`, `--verbose`)
   - ERROR: If the script exits non-zero, report the error output

4. **Report results:**
   - Summarize what was synced (skill count, agent count)
   - If `--prune` was used, report what was removed

## Reference

- Source repo: `{{CANONICAL_SYNC_HOME}}`
- Config: `.canonical/sync-config.json` (enable/disable agents)
- Skills source: `.canonical/skills/` (single source of truth)
- Manifest: `.canonical-sync-manifest.json` in each agent's skills dir (tracks synced skills)
