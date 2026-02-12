# Canonical Sync — Build Prompt

Version 1.2 — 2026-02-12

## What You Are Building

You are building **Canonical Sync** — a per-project tool that maintains a single source of truth for AI agent skills (`.canonical/skills/`) and copies them to each agent's expected directory within the same project. This solves the problem of maintaining identical skill files across `.claude/skills/`, `.codex/skills/`, `.opencode/skills/`, `.gemini/skills/`, etc.

**This is a brand new, empty repository.** You are creating everything from scratch. The repo root IS the project root — do not create a nested `canonical-sync/` folder inside it.

## Why This Exists

Every AI coding agent expects skills in its own directory. Without this tool, developers either manually duplicate skills into each agent folder (error-prone, out-of-sync) or use symlinks (unreliable — see Agent Compatibility below). Canonical Sync uses **file copies** as the sync mechanism because copy-based sync is more reliable across agents than symlinks.

The tool gets deployed into other project repos and runs there. The same distribution pattern as Flowji's git-commit-summaries tool.

## Architecture Decisions (Already Made)

1. **Copy-based sync, not symlinks.** Symlink support is inconsistent across agents. Copies are universally reliable.
2. **Skills only for v1.** Commands are planned for a future version but out of scope now (see Future: Commands below).
3. **Per-project, not global.** Each repo has its own `.canonical/skills/` and its own sync. Skills are project-specific.
4. **Lives under `.flowji/tools/canonical-sync/`** when deployed into a target repo.
5. **Two init flows:** a global command for the repo owner (runs from their Mac) and a repo-level init for team members who clone.
6. **Auto-discovery on first deploy.** The deploy script scans for existing agent directories and auto-enables them in the config. All supported agents are listed in config but disabled by default unless detected.

## Directory Structure to Create

This is the structure of the canonical-sync source repository (the repo you are building):

```
<repo-root>/
├── .canonical/
│   └── skills/
│       └── .gitkeep
├── .flowji/
│   └── tools/
│       └── canonical-sync/
│           ├── canonical-sync.sh          # Core sync script
│           ├── deploy_new_repo.sh         # Deploy tool to a target repo
│           ├── init_from_repo.sh          # Team member init (post-clone)
│           ├── install_global_command.sh   # Install /canonical-sync command
│           ├── update_repo.sh             # Update tool in a target repo
│           ├── update_all.sh              # Batch update all registered repos
│           ├── config/
│           │   └── default-agents.json    # Default agent configuration
│           └── templates/
│               ├── canonical-sync-command.md   # Claude Code /command template
│               ├── agents-md-block.md         # AGENTS.md managed block template
│               └── gitignore-block.txt        # .gitignore additions template
├── deployment-registry.json
├── AGENTS.md
├── CHANGELOG.md
├── INSTALL.md
├── README.md
└── VERSION
```

When deployed to a target repo, only `.flowji/tools/canonical-sync/` and `.canonical/` (if not already present) are copied across. The deployment-registry, docs, and version files stay in the source repo only.

## Core Script: `canonical-sync.sh`

This is the main script that performs the sync. It must:

1. Read `.canonical/skills/` in the current project directory
2. For each skill folder found, copy it to every enabled agent's skills directory
3. Track what it synced (stdout summary)
4. Be idempotent — safe to run repeatedly
5. Handle the case where `.canonical/skills/` is empty or missing gracefully
6. Clean up stale skills in agent directories that no longer exist in `.canonical/skills/` (with a `--prune` flag, NOT by default)

### Agent Target Directories (Project-Level)

These are the directories the sync script writes to, relative to the project root:

| Agent | Target Directory |
|-------|-----------------|
| Claude Code | `.claude/skills/<skill-name>/` |
| OpenAI Codex CLI | `.codex/skills/<skill-name>/` |
| OpenCode | `.opencode/skills/<skill-name>/` |
| Gemini CLI | `.gemini/skills/<skill-name>/` |
| GitHub Copilot | `.github/skills/<skill-name>/` |
| Qwen | `.qwen/skills/<skill-name>/` |

### Agent Configuration: `sync-config.json`

Lives at `.canonical/sync-config.json`. The sync script reads this to determine which agents to target.

```json
{
  "version": "1.0",
  "sync_types": {
    "skills": true,
    "commands": false
  },
  "agents": {
    "claude":   { "enabled": false, "skills_dir": ".claude/skills" },
    "codex":    { "enabled": false, "skills_dir": ".codex/skills" },
    "opencode": { "enabled": false, "skills_dir": ".opencode/skills" },
    "gemini":   { "enabled": false, "skills_dir": ".gemini/skills" },
    "copilot":  { "enabled": false, "skills_dir": ".github/skills" },
    "qwen":     { "enabled": false, "skills_dir": ".qwen/skills" }
  }
}
```

Key points:

- **All agents default to `"enabled": false`.** The deploy script's auto-discovery step enables agents where it finds existing directories (see Deploy Script below).
- **`sync_types` is a forward-looking field.** `skills` is `true` for v1. `commands` is `false` and not yet implemented. The sync script should check `sync_types.skills` before syncing skills. This avoids a breaking config change when commands are added later.
- If no config file exists at all, the sync script should error with: `"No sync-config.json found. Run deploy_new_repo.sh or create .canonical/sync-config.json"`

### Default Agent Configuration File

`config/default-agents.json` is the template used by the deploy script when creating a fresh `sync-config.json`. It contains the same structure as above with all agents disabled. It ships with the tool and should NOT be edited in target repos.

### Sync Behaviour

For each skill in `.canonical/skills/`:

1. The skill is a **folder** containing at minimum a `SKILL.md` file (and optionally `scripts/`, `references/`, `assets/` subdirectories)
2. Copy the **entire skill folder** (not just SKILL.md) to each enabled agent's skills directory
3. Use `rsync` or equivalent to only update changed files
4. Each agent skills directory should have a `.canonical-sync-manifest.json` that tracks which skills were placed there by canonical sync (so we never delete manually-added skills during prune)

### What Gets Committed to Git

- `.canonical/` — YES (this is the source of truth, shared with the team)
- `.canonical/sync-config.json` — YES (team-shared config)
- Agent directories (`.claude/skills/`, `.codex/skills/`, etc.) — YES (so team members who don't run the tool still get the skills)
- `.canonical-sync-manifest.json` files inside agent dirs — YES (tracks sync state)

## Deploy Script: `deploy_new_repo.sh`

Deploys canonical-sync into a target project repo. Usage: `./deploy_new_repo.sh /path/to/target/repo`

Must:

1. Copy `.flowji/tools/canonical-sync/` to the target repo
2. Create `.canonical/skills/` directory (with `.gitkeep`) if it doesn't exist
3. **Auto-discover agents:** Scan the target repo root for existing agent directories (`.claude/`, `.codex/`, `.opencode/`, `.gemini/`, `.github/`, `.qwen/`). For each directory found, enable that agent in the config.
4. Create `.canonical/sync-config.json` using `config/default-agents.json` as the template, with discovered agents set to `"enabled": true`
5. If a `sync-config.json` already exists, do NOT overwrite it — print a message saying config already exists and skip this step
6. Run the AGENTS.md update (see below)
7. Add the `.gitignore` entries if not already present
8. Print a summary: which agents were auto-detected, next steps

## Team Member Init: `init_from_repo.sh`

For team members who clone a repo that already has canonical-sync deployed. Run from the project root.

**Context:** Because agent skill directories are committed to git, a fresh clone already has the skills in every agent directory. This script exists for two scenarios:

- A team member has added new skills to `.canonical/skills/` and wants to sync them out
- A team member wants to verify everything is in sync after a pull

Must:

1. Verify `.flowji/tools/canonical-sync/` exists (if not, error: `"canonical-sync not deployed in this repo. Ask the repo owner to run deploy_new_repo.sh"`)
2. Verify `.canonical/skills/` exists
3. Run `canonical-sync.sh` to sync `.canonical/skills/` → agent directories
4. Print summary of what was synced or confirm everything is already up to date

This is NOT a first-time setup script. It's a convenience wrapper around `canonical-sync.sh` with pre-flight checks.

## Global Command: `install_global_command.sh`

Installs a `/canonical-sync` command for Claude Code (and equivalents for other agents) so the repo owner can initialise or sync any project from within their AI agent.

Install locations:

| Agent | Command Location |
|-------|-----------------|
| Claude Code | `~/.claude/commands/canonical-sync.md` |
| OpenCode | `~/.config/opencode/command/canonical-sync.md` |
| Codex | `~/.codex/prompts/canonical-sync.md` |

The command template (`templates/canonical-sync-command.md`) should instruct the agent to:

1. Check if `.flowji/tools/canonical-sync/` exists in the current project
2. **If not deployed:** Copy the tool from the source repo into the current project (same as `deploy_new_repo.sh` but triggered from within the agent). The template needs to know where the source repo lives — use `CANONICAL_SYNC_HOME` environment variable. The install script should prompt the user for this path and embed it in the command template.
3. **If already deployed:** Run `canonical-sync.sh` to sync
4. Report what was synced

### How the Global Command Differs from the Shell Scripts

The global command is a markdown prompt template that tells the AI agent what to do. The agent then executes the shell scripts on the user's behalf. The command template should reference the shell scripts by their paths (relative to the project root) and tell the agent to run them.

## AGENTS.md Update

Every repo that has canonical-sync deployed must have an AGENTS.md section explaining it. Use a managed block pattern (HTML comments as delimiters) so the block can be updated without clobbering the rest of AGENTS.md.

### Managed Block Delimiters

```markdown
<!-- canonical-sync:start -->
... managed content ...
<!-- canonical-sync:end -->
```

### Block Content Template

The managed block in AGENTS.md should explain:

- What `.canonical/skills/` is and that it's the single source of truth for skills in this project
- That skills are copied (not symlinked) to each agent's directory by the sync script
- How to add a new skill: create a folder in `.canonical/skills/<skill-name>/` containing at minimum a `SKILL.md` file, then run the sync
- How to run the sync: `bash .flowji/tools/canonical-sync/canonical-sync.sh`
- That manually-added skills in agent directories are safe — canonical-sync tracks its own via manifest and will not touch skills it didn't create
- Which agents are currently enabled (read from `sync-config.json` at the time the block is generated)

Keep this concise — a few short paragraphs, not a manual.

If AGENTS.md doesn't exist, create it with just the managed block. If it exists, insert the managed block at the end (or replace an existing block if delimiters are found).

## Update Scripts

### `update_repo.sh`

Updates canonical-sync tool files in a single target repo. Does NOT touch `.canonical/skills/` content, `sync-config.json`, or agent skill directories — only updates the tool scripts themselves.

Usage: `./update_repo.sh /path/to/target/repo`

### `update_all.sh`

Reads `deployment-registry.json` and runs `update_repo.sh` on every registered repo with `"status": "active"`.

## Deployment Registry

`deployment-registry.json` tracks which repos have canonical-sync deployed. Lives in the source repo only, not in target repos.

```json
{
  "schema_version": "1.0",
  "last_updated": "2026-02-12T00:00:00+11:00",
  "repositories": [
    {
      "path": "/Users/ostiimac/Forge/...",
      "version": "v0.1.0",
      "last_synced": "2026-02-12",
      "status": "active"
    }
  ]
}
```

## .gitignore Additions

The deploy script should add these to the target repo's `.gitignore` if not already present (via a managed block):

```
# canonical-sync:start — do not edit this block
# (no entries needed for v1 — all canonical-sync files are committed)
# canonical-sync:end
```

This block is a placeholder. In future versions, if we decide certain generated files shouldn't be committed, entries go here.

## Documentation Files

### README.md

Brief overview: what canonical-sync does, the problem it solves, and a quick-start (install global command → deploy to a project → add skills → sync).

### INSTALL.md

Two sections:

1. **For the repo owner** — How to install the global command and deploy to your first project
2. **For team members** — How to run init after cloning a repo that has canonical-sync

### CHANGELOG.md

Start with a v0.1.0 entry describing initial release with skills-only sync.

### VERSION

Contains `v0.1.0`.

## Agent Compatibility Notes

Embed these as comments in `canonical-sync.sh` and as a section in README.md. The sync script uses copies so these are informational, not blocking:

- **Claude Code**: Symlinks partially broken (issue #14836). Copies work perfectly.
- **Codex CLI**: Symlinks confirmed working (issue #8369 closed). Copies also work.
- **OpenCode**: Symlinks confirmed working (`followSymlinks: true` in source). Copies also work.
- **Gemini CLI**: Raw symlinks broken. Has `gemini skills link` command (v0.27.0+). Copies work.
- **GitHub Copilot**: Symlink behaviour undocumented. Copies work.
- **Qwen**: Undocumented. Copies assumed to work.

## Implementation Constraints

1. **Shell scripts only.** No Python, no Node, no external dependencies beyond standard macOS tools (`bash`, `rsync`, `jq`, `date`). Check for `jq` availability and provide a helpful error if missing.
2. **macOS first.** This runs on macOS. Don't add Linux/Windows compatibility unless it's trivial.
3. **Idempotent everything.** Every script must be safe to run multiple times.
4. **No destructive defaults.** The `--prune` flag is opt-in. Default behaviour only adds/updates, never deletes.
5. **Quiet by default, verbose with `--verbose`.** Normal output is a summary line. Verbose shows every file operation.
6. **All shell scripts must be executable.** Set `chmod +x` on every `.sh` file.

## Future: Commands (NOT for v1 — Context Only)

A future version will add `.canonical/commands/` as a second sync type alongside skills. This is explicitly out of scope for v1 but the architecture should not block it.

What makes commands harder than skills:

- Claude Code commands are Markdown files in `.claude/commands/*.md`
- Codex prompts are Markdown files in `.codex/prompts/*.md`
- **Qwen commands are TOML files** in `.qwen/commands/*.toml`
- **Gemini CLI commands are TOML files** in `.gemini/commands/*.toml`
- OpenCode commands are Markdown in `.config/opencode/command/*.md`

This means command sync will eventually need format conversion (Markdown ↔ TOML), which is why it's deferred. The `sync_types.commands` field in `sync-config.json` and the potential addition of `commands_dir` per agent in the config are the only forward-looking elements needed now. Do not build any command sync logic.

## What NOT to Build

- No web UI
- No daemon / file watcher
- No command sync or format conversion
- No remote/GitHub skill fetching
- No Cursor or Windsurf support (their SKILL.md support is via third-party MCP servers, not native)
- No interactive prompts during `canonical-sync.sh` — it must be non-interactive for CI/scripting use