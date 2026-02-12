# Canonical Sync

**A per-project tool that maintains a single source of truth for AI agent skills.**

## The Problem

Every AI coding agent expects skills in its own directory:
- Claude Code → `.claude/skills/`
- Codex CLI → `.codex/skills/`
- OpenCode → `.opencode/skills/`
- Gemini CLI → `.gemini/skills/`
- GitHub Copilot → `.github/skills/`
- Qwen → `.qwen/skills/`

Without this tool, you either:
1. Manually duplicate skills into each agent folder (error-prone, out-of-sync)
2. Use symlinks (unreliable — see Agent Compatibility below)

## The Solution

Canonical Sync uses **file copies** to sync skills from `.canonical/skills/` (single source of truth) to each agent's expected directory. Copies are universally reliable across all agents.

## Quick Start

### For Repo Owners

1. **Install the global command** (optional but recommended):
   ```bash
   cd /path/to/canonical-sync
   bash .flowji/tools/canonical-sync/install_global_command.sh
   ```

2. **Deploy to your first project**:
   ```bash
   bash /path/to/canonical-sync/.flowji/tools/canonical-sync/deploy_new_repo.sh /path/to/your/project
   ```

   Or use the global command from within your AI agent:
   ```
   /canonical-sync
   ```

3. **Add skills**:
   ```bash
   cd /path/to/your/project
   mkdir -p .canonical/skills/my-skill
   # Add SKILL.md and other files to the skill folder
   ```

4. **Sync**:
   ```bash
   bash .flowji/tools/canonical-sync/canonical-sync.sh
   ```

### For Team Members

After cloning a repo that has canonical-sync:

```bash
cd /path/to/project
bash .flowji/tools/canonical-sync/init_from_repo.sh
```

This verifies the tool is deployed and syncs any new skills.

## How It Works

1. **Source of truth**: `.canonical/skills/` contains all project skills
2. **Auto-discovery**: Deploy script detects existing agent directories and enables them
3. **Sync**: `canonical-sync.sh` copies skills from `.canonical/skills/` to each enabled agent's directory
4. **Manifest tracking**: Each agent directory gets a `.canonical-sync-manifest.json` that tracks which skills were synced
5. **Safety**: Manually-added skills are never touched (only skills in the manifest are managed)

## Project Structure

When deployed to a target repo:

```
your-project/
├── .canonical/
│   ├── skills/               # Source of truth for skills
│   └── sync-config.json      # Configuration (which agents to sync to)
├── .flowji/
│   └── tools/
│       └── canonical-sync/   # Tool files (scripts, config, templates)
├── .claude/skills/           # Auto-synced (if Claude Code enabled)
├── .codex/skills/            # Auto-synced (if Codex enabled)
└── AGENTS.md                 # Contains canonical-sync documentation block
```

## Commands

### Sync Skills

```bash
bash .flowji/tools/canonical-sync/canonical-sync.sh
```

Options:
- `--prune` - Remove skills from agent directories that no longer exist in `.canonical/skills/`
- `--verbose` - Show detailed output for every operation

### Deploy to New Repo

```bash
bash /path/to/canonical-sync/.flowji/tools/canonical-sync/deploy_new_repo.sh /path/to/target/repo
```

### Team Member Init

```bash
bash .flowji/tools/canonical-sync/init_from_repo.sh
```

### Install Global Command

```bash
bash .flowji/tools/canonical-sync/install_global_command.sh
```

## Configuration

Edit `.canonical/sync-config.json` to enable/disable agents:

```json
{
  "version": "1.0",
  "sync_types": {
    "skills": true,
    "commands": false
  },
  "agents": {
    "claude":   { "enabled": true, "skills_dir": ".claude/skills" },
    "codex":    { "enabled": false, "skills_dir": ".codex/skills" }
  }
}
```

## Agent Compatibility

Canonical Sync uses copies, so these compatibility notes are informational:

- **Claude Code**: Symlinks partially broken (issue #14836). Copies work perfectly.
- **Codex CLI**: Symlinks confirmed working (issue #8369 closed). Copies also work.
- **OpenCode**: Symlinks confirmed working (`followSymlinks: true`). Copies also work.
- **Gemini CLI**: Raw symlinks broken. Has `gemini skills link` command (v0.27.0+). Copies work.
- **GitHub Copilot**: Symlink behaviour undocumented. Copies work.
- **Qwen**: Undocumented. Copies assumed to work.

## Deployment Model

Each repo is **self-contained** once canonical-sync is deployed. You don't need the source repo anymore. The "pull model" means:

- Team members clone and have everything they need
- No central registry of deployments
- Each repo independently manages its own skills

## Future: Commands

v1 supports skills only. A future version will add `.canonical/commands/` sync, but this requires format conversion (Markdown ↔ TOML) for some agents, which is why it's deferred.

## Requirements

- macOS (primary platform)
- Bash 4.0+
- `jq` (install with `brew install jq`)
- `rsync` (pre-installed on macOS)

## License

MIT

## Version

v0.1.0 — Initial release with skills-only sync
