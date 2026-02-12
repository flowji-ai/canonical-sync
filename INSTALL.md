# Installation Guide

This guide covers installation for both repo owners and team members.

## Prerequisites

- macOS (primary platform)
- `jq` installed: `brew install jq`
- Git repository (recommended but not required)

## For Repo Owners

Repo owners deploy canonical-sync to their projects and set up the global command.

### Step 1: Clone canonical-sync source repo

```bash
cd ~/your/preferred/location
git clone <canonical-sync-repo-url>
cd canonical-sync
```

### Step 2: Install global command (Optional)

This enables you to use `/canonical-sync` from within your AI agent in any project.

```bash
bash .flowji/tools/canonical-sync/install_global_command.sh
```

The installer will:
- Prompt for the source repo location (defaults to current directory)
- Install commands for Claude Code, OpenCode, and Codex (if those agents are installed)
- Embed the source repo path in the command template

After installation, you can use `/canonical-sync` from within any project in your AI agent.

### Step 3: Deploy to your first project

**Option A: Using the deploy script directly**

```bash
bash .flowji/tools/canonical-sync/deploy_new_repo.sh /path/to/your/project
```

**Option B: Using the global command** (if you completed Step 2)

1. Open your AI agent (Claude Code, etc.)
2. Navigate to your project: `cd /path/to/your/project`
3. Run: `/canonical-sync`

The deploy process will:
- Copy tool files to `.flowji/tools/canonical-sync/`
- Create `.canonical/skills/` directory
- Auto-discover existing agent directories (`.claude/`, `.codex/`, etc.)
- Create `.canonical/sync-config.json` with discovered agents enabled
- Update or create `AGENTS.md` with canonical-sync documentation
- Add .gitignore entries

### Step 4: Add your first skill

```bash
cd /path/to/your/project
mkdir -p .canonical/skills/my-first-skill
```

Create `.canonical/skills/my-first-skill/SKILL.md`:

```markdown
# My First Skill

This is my first canonical skill!

## What it does

[Description here]

## Usage

[Usage instructions here]
```

### Step 5: Sync

```bash
bash .flowji/tools/canonical-sync/canonical-sync.sh
```

Or use the global command:

```
/canonical-sync
```

You should see output like:

```
✓ Synced 1 skill(s) to 2 agent(s)
```

### Step 6: Commit and push

```bash
git add .canonical/ .flowji/ .claude/ .codex/ AGENTS.md .gitignore
git commit -m "Deploy canonical-sync and add first skill"
git push
```

## For Team Members

Team members clone a repo that already has canonical-sync deployed.

### After cloning

1. **Verify the tool is present**:
   ```bash
   ls .flowji/tools/canonical-sync/
   ```

2. **Run team member init**:
   ```bash
   bash .flowji/tools/canonical-sync/init_from_repo.sh
   ```

This script:
- Verifies canonical-sync is deployed
- Verifies `.canonical/skills/` exists
- Runs a sync to ensure everything is up to date

### Adding new skills as a team member

1. Create skill in `.canonical/skills/<skill-name>/`
2. Add `SKILL.md` and other files
3. Sync:
   ```bash
   bash .flowji/tools/canonical-sync/canonical-sync.sh
   ```
4. Commit and push:
   ```bash
   git add .canonical/ .claude/ .codex/ # etc
   git commit -m "Add new skill: <skill-name>"
   git push
   ```

## Verification

After deployment, your project should have:

```
your-project/
├── .canonical/
│   ├── skills/
│   └── sync-config.json
├── .flowji/
│   └── tools/
│       └── canonical-sync/
├── .claude/skills/          # If Claude Code detected
├── .codex/skills/           # If Codex detected
└── AGENTS.md
```

Check config to see which agents are enabled:

```bash
cat .canonical/sync-config.json
```

## Troubleshooting

### "jq is required but not installed"

Install jq:
```bash
brew install jq
```

### "No sync-config.json found"

You need to deploy canonical-sync first:
```bash
bash /path/to/canonical-sync/.flowji/tools/canonical-sync/deploy_new_repo.sh .
```

### "No skills found"

Add a skill to `.canonical/skills/`:
```bash
mkdir -p .canonical/skills/example-skill
echo "# Example Skill" > .canonical/skills/example-skill/SKILL.md
```

### Sync doesn't seem to work

1. Check config: `cat .canonical/sync-config.json`
2. Verify agents are enabled: `jq '.agents' .canonical/sync-config.json`
3. Run with verbose flag: `bash .flowji/tools/canonical-sync/canonical-sync.sh --verbose`

## Next Steps

- Read [README.md](README.md) for architecture overview
- Check [AGENTS.md](AGENTS.md) for project-specific documentation
- See [CHANGELOG.md](CHANGELOG.md) for version history
